import 'dart:async';
<<<<<<< HEAD
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:http/http.dart' as http;
import 'package:common/api/api_client.dart';
import 'package:common/webrtc/webrtc_manager.dart';
import '../../services/doctor_api_service.dart';
import 'create_prescription_page.dart';
import 'clinical_notes_page.dart';
=======
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:common/api/api_client.dart';
import 'package:common/webrtc/webrtc_manager.dart';
import '../../services/doctor_api_service.dart';
>>>>>>> 92e4322a456a3b9462e58768f4d094b088214c41

class VideoCallPage extends StatefulWidget {
  final int callId;
  final String patientName;
  final bool isVideoCall;
  final String? accessToken;

  const VideoCallPage({
    super.key,
    required this.callId,
    required this.patientName,
    this.isVideoCall = true,
    this.accessToken,
  });

  @override
  State<VideoCallPage> createState() => _VideoCallPageState();
}

class _VideoCallPageState extends State<VideoCallPage> {
  final ApiClient _api = ApiClient();
  WebRTCManager? _webrtcManager;
  
  RTCVideoRenderer? _localRenderer;
  RTCVideoRenderer? _remoteRenderer;
  
  bool _isInitialized = false;
  bool _isConnecting = false;
  bool _isConnected = false;
  bool _isMuted = false;
  bool _isVideoEnabled = true;
  bool _isSpeakerEnabled = false;
  
<<<<<<< HEAD
  int? _patientId; // Store patient ID from call data
  
=======
>>>>>>> 92e4322a456a3b9462e58768f4d094b088214c41
  String? _error;
  Timer? _callTimer;
  int _callDuration = 0;
  DateTime? _callStartTime;

  @override
  void initState() {
    super.initState();
    // Set API base URL from DoctorApiService (which handles detection)
    ApiClient.setManualBaseUrl(DoctorApiService.baseUrl);
    
    if (widget.accessToken != null) {
      _api.setManualAccessToken(widget.accessToken);
    }
<<<<<<< HEAD
    _fetchPatientId(); // Fetch patient ID from call
    _initializeWebRTC();
  }

  Future<void> _fetchPatientId() async {
    try {
      // Get the base URL from DoctorApiService
      final baseUrl = DoctorApiService.baseUrl;
      final url = '$baseUrl/calls/${widget.callId}/';
      
      // Make direct HTTP request with authentication
      final headers = <String, String>{
        'Content-Type': 'application/json',
      };
      
      if (widget.accessToken != null) {
        headers['Authorization'] = 'Bearer ${widget.accessToken}';
      }
      
      final response = await http.get(
        Uri.parse(url),
        headers: headers,
      ).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        if (data['user'] != null) {
          setState(() {
            _patientId = data['user'] as int?;
          });
          print('[VideoCall] Patient ID fetched: $_patientId');
        }
      } else {
        print('[VideoCall] Failed to fetch call details: ${response.statusCode}');
      }
    } catch (e) {
      print('[VideoCall] Error fetching patient ID: $e');
      // Don't show error to user, just log it
    }
  }

=======
    _initializeWebRTC();
  }

>>>>>>> 92e4322a456a3b9462e58768f4d094b088214c41
  Future<void> _initializeWebRTC() async {
    setState(() {
      _isConnecting = true;
      _error = null;
    });

    try {
      // Initialize video renderers
      _localRenderer = RTCVideoRenderer();
      _remoteRenderer = RTCVideoRenderer();
      
      await _localRenderer!.initialize();
      await _remoteRenderer!.initialize();

      // Create WebRTC manager
      _webrtcManager = WebRTCManager(
        callId: widget.callId,
        isVideoCall: widget.isVideoCall,
        accessToken: widget.accessToken,
        onConnectionStateChanged: (isConnected) {
          if (!mounted) return;
          setState(() {
            _isConnected = isConnected;
            if (_isConnected && _callStartTime == null) {
              _callStartTime = DateTime.now();
              _startCallTimer();
            }
          });
        },
        onCallEnded: () {
          if (!mounted) return;
          Navigator.pop(context);
        },
        onError: (error) {
          if (!mounted) return;
          setState(() {
            _error = error;
            _isConnecting = false;
          });
        },
      );

      // Initialize WebRTC
      final initialized = await _webrtcManager!.initialize(
        localRenderer: _localRenderer,
        remoteRenderer: _remoteRenderer,
      );

      if (!initialized) {
        throw Exception('Failed to initialize WebRTC');
      }

      // Create offer to join the call (doctor is answering the user's call)
      await _webrtcManager!.createOffer();

      if (!mounted) return;
      setState(() {
        _isInitialized = true;
        _isConnecting = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to initialize call: $e';
        _isConnecting = false;
      });
    }
  }

  void _startCallTimer() {
    _callTimer?.cancel();
    _callTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        _callDuration++;
      });
    });
  }

  String _formatDuration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final secs = seconds % 60;
    
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  void _toggleMute() {
    setState(() {
      _isMuted = !_isMuted;
    });
    _webrtcManager?.toggleMute();
  }

  void _toggleVideo() {
    if (widget.isVideoCall) {
      setState(() {
        _isVideoEnabled = !_isVideoEnabled;
      });
      _webrtcManager?.toggleVideo();
    }
  }

  void _toggleSpeaker() {
    setState(() {
      _isSpeakerEnabled = !_isSpeakerEnabled;
    });
    _webrtcManager?.toggleSpeaker();
  }

  Future<void> _endCall() async {
    try {
      await _webrtcManager?.endCall();
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error ending call: $e')),
      );
    }
  }

<<<<<<< HEAD
  Future<void> _openPrescriptionPage() async {
    try {
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CreatePrescriptionPage(
            patientName: widget.patientName,
            consultId: widget.callId.toString(),
            patientId: _patientId, // Use fetched patient ID
          ),
        ),
      );

      if (result != null && mounted) {
        // Handle prescription creation result
        final medications = result['medications'] as List<Map<String, String>>;
        final patientId = result['patient_id'] as int?;
        
        if (patientId == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Unable to create prescription: Patient ID not found'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        // Create prescriptions via DoctorApiService
        final doctorApi = DoctorApiService();
        await doctorApi.initialize();
        
        // Set the access token if available
        if (widget.accessToken != null) {
          await doctorApi.setAccessToken(widget.accessToken);
        }

        bool allSuccess = true;
        for (final med in medications) {
          try {
            await doctorApi.createPrescription(
              patientId: patientId,
              medication: med['medication'] ?? '',
              strength: med['strength'],
              frequency: med['frequency'],
              duration: med['duration'],
              instructions: med['instructions'],
            );
          } catch (e) {
            allSuccess = false;
            print('Error creating prescription: $e');
          }
        }

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              allSuccess
                  ? 'Prescription(s) created successfully'
                  : 'Some prescriptions failed to create',
            ),
            backgroundColor: allSuccess ? Colors.green : Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error opening prescription page: $e')),
      );
    }
  }

  Future<void> _openClinicalNotesPage() async {
    try {
      // Initialize DoctorApiService
      final doctorApi = DoctorApiService();
      await doctorApi.initialize();
      
      // Set the access token if available
      if (widget.accessToken != null) {
        await doctorApi.setAccessToken(widget.accessToken);
      }

      // Navigate to clinical notes page
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ClinicalNotesPage(
            patientName: widget.patientName,
            patientId: _patientId, // Use fetched patient ID
            consultId: widget.callId,
            apiService: doctorApi,
          ),
        ),
      );

      // No need to handle return value - clinical notes are saved directly
      if (!mounted) return;
      
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error opening clinical notes page: $e')),
      );
    }
  }

=======
>>>>>>> 92e4322a456a3b9462e58768f4d094b088214c41
  @override
  void dispose() {
    _callTimer?.cancel();
    _webrtcManager?.dispose();
    _localRenderer?.dispose();
    _remoteRenderer?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text('Call with ${widget.patientName}'),
        backgroundColor: Colors.black87,
        actions: [
          if (_isConnected)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                _formatDuration(_callDuration),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              _error!,
              style: const TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }

    if (_isConnecting || !_isInitialized) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 16),
            Text(
              'Connecting...',
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
          ],
        ),
      );
    }

    return Stack(
      children: [
        // Remote video (full screen)
        if (widget.isVideoCall && _remoteRenderer != null)
          Positioned.fill(
            child: RTCVideoView(
              _remoteRenderer!,
              objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
              mirror: false,
            ),
          )
        else
          // Audio call placeholder
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.person, size: 100, color: Colors.white70),
                const SizedBox(height: 16),
                Text(
                  widget.patientName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _isConnected ? 'Connected' : 'Connecting...',
                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                ),
              ],
            ),
          ),

        // Local video (picture-in-picture)
        if (widget.isVideoCall && _localRenderer != null && _isVideoEnabled)
          Positioned(
            top: 16,
            right: 16,
            width: 120,
            height: 160,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: RTCVideoView(
                _localRenderer!,
                objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                mirror: true,
              ),
            ),
          ),

        // Controls at bottom
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Colors.black.withOpacity(0.8),
                  Colors.transparent,
                ],
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Mute button
                _buildControlButton(
                  icon: _isMuted ? Icons.mic_off : Icons.mic,
                  label: _isMuted ? 'Unmute' : 'Mute',
                  onPressed: _toggleMute,
                  backgroundColor: _isMuted ? Colors.red : Colors.white24,
                ),

                // Video toggle (only for video calls)
                if (widget.isVideoCall)
                  _buildControlButton(
                    icon: _isVideoEnabled ? Icons.videocam : Icons.videocam_off,
                    label: _isVideoEnabled ? 'Stop Video' : 'Start Video',
                    onPressed: _toggleVideo,
                    backgroundColor: _isVideoEnabled ? Colors.white24 : Colors.red,
                  ),

                // Speaker toggle
                _buildControlButton(
                  icon: _isSpeakerEnabled ? Icons.volume_up : Icons.volume_down,
                  label: _isSpeakerEnabled ? 'Speaker' : 'Earpiece',
                  onPressed: _toggleSpeaker,
                  backgroundColor: _isSpeakerEnabled ? Colors.blue : Colors.white24,
                ),

<<<<<<< HEAD
                // Prescription button
                _buildControlButton(
                  icon: Icons.medical_services,
                  label: 'Prescription',
                  onPressed: _openPrescriptionPage,
                  backgroundColor: Colors.green.shade700,
                ),

                // Clinical Notes button
                _buildControlButton(
                  icon: Icons.note_add,
                  label: 'Notes',
                  onPressed: _openClinicalNotesPage,
                  backgroundColor: Colors.blue.shade700,
                ),

=======
>>>>>>> 92e4322a456a3b9462e58768f4d094b088214c41
                // End call button
                _buildControlButton(
                  icon: Icons.call_end,
                  label: 'End',
                  onPressed: _endCall,
                  backgroundColor: Colors.red,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    Color backgroundColor = Colors.white24,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: backgroundColor,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(color: Colors.white, fontSize: 12),
        ),
      ],
    );
  }
}