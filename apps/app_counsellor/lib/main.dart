import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_core/firebase_core.dart';
import 'package:common/api/api_client.dart';
import 'package:common/utils/app_logger.dart';
import 'package:common/services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/counselor_dashboard.dart';
import 'screens/login_screen.dart';
import 'screens/session_screen.dart';
import 'models/session.dart';

// Global logger instance for app_counsellor
final appLogger = AppLogger('COUNSELLOR_APP');

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  appLogger.info('=== COUNSELLOR APP STARTING ===');
  appLogger.debug('Initializing Counsellor App...');

  // Initialize Firebase (skip on web due to compatibility issues)
  try {
    if (!kIsWeb) {
      await Firebase.initializeApp();
      appLogger.info('Firebase initialized');
    } else {
      appLogger.info('Skipping Firebase initialization on web');
    }
  } catch (e) {
    appLogger.warning('Firebase initialization failed: $e');
  }

  // Initialize notifications for counsellor app
  try {
    // Initialize without passing the callback to keep compatibility with the
    // web stub (which accepts the parameter but doesn't expose a field).
    await NotificationService().initialize(appType: 'counsellor');
    // Set the callback dynamically. The IO implementation exposes an
    // `onNotificationTap` field; set it through `dynamic` to avoid compile
    // errors on web where the stub may not declare it as a public field.
    try {
      (NotificationService() as dynamic).onNotificationTap =
          (Map<String, dynamic> data) {};
    } catch (_) {
      // Ignore if the stub does not support setting the field.
    }
    appLogger.info('Notification service initialized');
  } catch (e) {
    appLogger.warning('Notification service initialization failed: $e');
  }

  // Auto-detect backend port on startup
  try {
    final detectedUrl = await ApiClient.detectBackendPort();
    appLogger.info('Backend detected at: $detectedUrl');
    // Small delay to ensure detection is fully complete
    await Future.delayed(const Duration(milliseconds: 100));
  } catch (e) {
    appLogger.warning('Port detection failed, using default: $e');
  }

  // Force portrait orientation for mobile
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const CounselorApp());
}

class CounselorApp extends StatelessWidget {
  const CounselorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Counselor Portal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C63FF),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        cardTheme: const CardThemeData(elevation: 2),
        // Mobile-optimized theme
        appBarTheme: const AppBarTheme(centerTitle: false, elevation: 0),
        // Optimize touch targets for mobile
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  final ApiClient _api = ApiClient();
  bool _checking = true;
  bool _isAuthenticated = false;

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    try {
      // First check if backend is reachable
      final isBackendHealthy = await ApiClient.checkBackendHealth();
      if (!isBackendHealthy) {
        appLogger.warning('Backend not reachable during auth check');
        if (mounted) {
          setState(() {
            _isAuthenticated = false;
            _checking = false;
          });
        }
        return;
      }

      // Check if user is logged in and is a counselor
      final profile = await _api.getCounsellorProfile().timeout(
            const Duration(seconds: 5),
            onTimeout: () => throw TimeoutException('Auth check timed out'),
          );
      if (mounted) {
        setState(() {
          // Profile is a Map, so check if it's not empty
          _isAuthenticated = profile.isNotEmpty;
          _checking = false;
        });
      }

      // If authenticated, check for a persisted active session id for the counsellor
      if (_isAuthenticated && mounted) {
        try {
          final prefs = await SharedPreferences.getInstance();
          final saved = prefs.getString('counsellor_active_session_id');
          if (saved != null && saved.isNotEmpty) {
            final sid = int.tryParse(saved);
            if (sid != null) {
              try {
                final sessionJson = await _api.fetchUpcomingSessionRaw(sid);
                final status =
                    (sessionJson['session_status'] as String?) ?? 'scheduled';

                // Only navigate to session screen if still in progress or scheduled
                if (status == 'in_progress' || status == 'scheduled') {
                  // map backend naming/values to local model shape
                  final typeStr =
                      (sessionJson['session_type'] as String?) == 'one_on_one'
                          ? 'voice'
                          : 'chat';
                  String statusStr = 'scheduled';
                  switch (status) {
                    case 'in_progress':
                      statusStr = 'inProgress';
                      break;
                    case 'completed':
                      statusStr = 'completed';
                      break;
                    case 'cancelled':
                      statusStr = 'cancelled';
                      break;
                    case 'no_show':
                      statusStr = 'noShow';
                      break;
                    case 'scheduled':
                    default:
                      statusStr = 'scheduled';
                  }

                  final mapped = <String, dynamic>{
                    'id': sessionJson['id']?.toString(),
                    'clientId': (sessionJson['user_id'] ?? sessionJson['user'])
                        ?.toString(),
                    'clientName': sessionJson['user_username'] ??
                        sessionJson['user']?.toString() ??
                        '',
                    'clientPhoto': null,
                    'counselorId': (sessionJson['counsellor_id'] ??
                                sessionJson['counsellor'])
                            ?.toString() ??
                        '',
                    // Session.fromJson expects camelCase ISO strings for datetimes
                    'scheduledTime': sessionJson['start_time'],
                    'startTime': sessionJson['actual_start_time'],
                    'endTime': sessionJson['actual_end_time'],
                    'type': typeStr,
                    'status': statusStr,
                    'notes': sessionJson['notes'] ?? '',
                    'riskLevel': sessionJson['risk_level'] ?? 'none',
                    'isEscalated':
                        sessionJson['manual_flag'] == 'red' ? true : false,
                    'durationMinutes': sessionJson['duration_minutes'] ?? 60,
                  };

                  // Convert map into Session instance using Session.fromJson
                  // Navigation must happen after the current frame to ensure the
                  // dashboard is mounted.
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    try {
                      final sessionObj = Session.fromJson(mapped);
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => SessionScreen(session: sessionObj),
                      ));
                    } catch (e) {
                      appLogger
                          .warning('Failed to construct Session object: $e');
                    }
                  });
                } else {
                  // Session no longer joinable; clear persisted id
                  await prefs.remove('counsellor_active_session_id');
                }
              } catch (e) {
                appLogger.warning(
                    'Failed to fetch persisted session from server: $e');
                // Clear to avoid repeated failures
                await prefs.remove('counsellor_active_session_id');
              }
            } else {
              // Invalid id saved; clear it
              await prefs.remove('counsellor_active_session_id');
            }
          }
        } catch (e) {
          appLogger.warning('Error while checking persisted session id: $e');
        }
      }
    } catch (e) {
      appLogger.debug('Auth check failed (expected if not logged in): $e');
      if (mounted) {
        setState(() {
          _isAuthenticated = false;
          _checking = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return _isAuthenticated ? const CounselorDashboard() : const LoginScreen();
  }
}
