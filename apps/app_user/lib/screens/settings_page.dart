import 'package:flutter/material.dart';

import 'package:common/api/api_client.dart';
import 'package:common/widgets/widgets.dart';
import 'login_screen.dart';
import '../services/language_service.dart';
import '../l10n/app_localizations.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final ApiClient _api = ApiClient();
  final LanguageService _languageService = LanguageService.instance;

  bool _loading = true;
  bool _updating = false;
  String? _error;
  UserSettings? _settings;
  Map<String, dynamic>? _profileData;

  @override
  void initState() {
    super.initState();
    _load();
    // Sync language service with settings when loaded
    _languageService.addListener(_onLanguageChanged);
  }

  @override
  void dispose() {
    _languageService.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    // Language changed, rebuild to show new locale
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _api.fetchUserSettings();
      final profile = await _api.getProfile();
      if (!mounted) return;

      // Sync language service with backend settings
      if (data.language.isNotEmpty) {
        await _languageService.setLanguage(data.language);
      }

      setState(() {
        _settings = data;
        _profileData = profile;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Unable to load settings. $error';
      });
    }
  }

  Future<void> _updateSettings({
    bool? notificationsEnabled,
    bool? prefersDarkMode,
    String? language,
  }) async {
    if (_settings == null) return;
    final previous = _settings!;
    final updated = previous.copyWith(
      notificationsEnabled: notificationsEnabled,
      prefersDarkMode: prefersDarkMode,
      language: language,
    );
    setState(() {
      _settings = updated;
      _updating = true;
    });

    try {
      final result = await _api.updateUserSettings(
        notificationsEnabled: updated.notificationsEnabled,
        prefersDarkMode: updated.prefersDarkMode,
        language: updated.language,
      );
      if (!mounted) return;

      // Update app language if language was changed
      if (language != null && language != previous.language) {
        await _languageService.setLanguage(language);
      }

      setState(() {
        _settings = result;
        _updating = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _settings = previous;
        _updating = false;
      });
      final l10n = AppLocalizations.of(context);
      showErrorSnackBar(
          context,
          l10n != null
              ? '${l10n.translate("update_failed")}: $error'
              : 'Update failed: $error');
    }
  }

  Future<void> _logout() async {
    final l10n = AppLocalizations.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n?.logout ?? 'Logout',
            style: const TextStyle(color: Colors.black87)),
        content: Text(
          l10n?.logoutConfirmation ?? 'Are you sure you want to logout?',
          style: const TextStyle(color: Colors.black87),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n?.cancel ?? 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n?.logout ?? 'Logout'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await _api.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _openAccountBottomSheet() {
    final settings = _settings;
    if (settings == null) {
      return;
    }
    final theme = Theme.of(context);
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        // Changed to AlertDialog
        backgroundColor: Colors.white, // Ensure white background for the dialog
        contentPadding: const EdgeInsets.all(20),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero, // 👈 rectangle shape
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Account details',
              style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            const SizedBox(height: 12),
            _AccountDetailRow(
                label: 'Name', value: settings.fullName ?? 'Not set'),
            // Show email fetched from profile if available
            _AccountDetailRow(
              label: 'Email',
              value: _profileData != null
                  ? (_profileData!['email'] as String?) ?? 'Not set'
                  : 'Not set',
            ),
            _AccountDetailRow(
                label: 'Nickname', value: settings.nickname ?? 'Not set'),
            _AccountDetailRow(
                label: 'Phone', value: settings.phone ?? 'Not set'),
            _AccountDetailRow(
              label: 'Age',
              value: settings.age != null ? settings.age.toString() : 'Not set',
            ),
            _AccountDetailRow(
                label: 'Gender', value: settings.gender ?? 'Not set'),
            const SizedBox(height: 12),
            Text(
              'To update these details, visit the profile section on the dashboard.',
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> _showLanguageDialog(String current) {
    final languages = LanguageService.supportedLanguages;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        contentPadding: const EdgeInsets.all(20),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n?.language ?? 'Language',
              style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            const SizedBox(height: 12),
            ...languages.map(
              (lang) => ListTile(
                title:
                    Text(lang, style: const TextStyle(color: Colors.black87)),
                trailing: current == lang
                    ? const Icon(Icons.check, color: Colors.teal)
                    : null,
                onTap: () => Navigator.pop(context, lang),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;

    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(
            title:
                const Text('Settings', style: TextStyle(color: Colors.white)),
            backgroundColor: Color(0xFF7E57C2)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _error!,
                  style: const TextStyle(color: Colors.red),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _load,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final settings = _settings!;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n?.settings ?? 'Settings',
            style: const TextStyle(color: Colors.white)),
        backgroundColor: primary,
        actions: [
          if (_updating)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              ),
            ),
        ],
      ),
      backgroundColor: const Color(0xFFFDFBFF),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 8),
          _SettingsCard(
            child: ListTile(
              leading: Icon(Icons.person_outline, color: primary),
              title: Text(
                l10n?.account ?? 'Account',
                style: const TextStyle(
                    color: Colors.black87, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                l10n?.manageAccountDetails ?? 'Manage your account details',
                style: const TextStyle(color: Colors.black54),
              ),
              trailing: const Icon(Icons.chevron_right, color: Colors.black54),
              onTap: _openAccountBottomSheet,
            ),
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            child: SwitchListTile(
              value: settings.notificationsEnabled,
              activeColor: primary,
              title: Text(
                l10n?.notifications ?? 'Notifications',
                style: const TextStyle(
                    color: Colors.black87, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                  l10n?.receiveUpdates ?? 'Receive updates and reminders',
                  style: const TextStyle(color: Colors.black54)),
              onChanged: (value) =>
                  _updateSettings(notificationsEnabled: value),
            ),
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            child: SwitchListTile(
              value: settings.prefersDarkMode,
              activeColor: primary,
              title: Text(
                l10n?.useDarkMode ?? 'Use dark mode',
                style: const TextStyle(
                    color: Colors.black87, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                l10n?.reduceEyeStrain ?? 'Reduce eye strain and save battery',
                style: const TextStyle(color: Colors.black54),
              ),
              onChanged: (value) => _updateSettings(prefersDarkMode: value),
            ),
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            child: ListTile(
              leading: Icon(Icons.language, color: primary),
              title: Text(
                l10n?.language ?? 'Language',
                style: const TextStyle(
                    color: Colors.black87, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(settings.language,
                  style: const TextStyle(color: Colors.black54)),
              trailing: const Icon(Icons.chevron_right, color: Colors.black54),
              onTap: () async {
                final selection = await _showLanguageDialog(settings.language);
                if (selection != null && selection != settings.language) {
                  _updateSettings(language: selection);
                }
              },
            ),
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            child: ListTile(
              leading: Icon(Icons.lock_outline, color: primary),
              title: Text(
                l10n?.privacySecurity ?? 'Privacy & Security',
                style: const TextStyle(
                    color: Colors.black87, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                  l10n?.managePermissions ?? 'Manage permissions and data',
                  style: const TextStyle(color: Colors.black54)),
              trailing: const Icon(Icons.chevron_right, color: Colors.black54),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const _InfoPage(
                    title: 'Privacy & Security',
                    message:
                        'Your privacy matters to us. All personal data is stored securely and used only to improve your wellness experience.',
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            child: ListTile(
              leading: Icon(Icons.info_outline, color: primary),
              title: Text(
                l10n?.about ?? 'About',
                style: const TextStyle(
                    color: Colors.black87, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(l10n?.appVersion ?? 'App version and legal info',
                  style: const TextStyle(color: Colors.black54)),
              trailing: const Icon(Icons.chevron_right, color: Colors.black54),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const _InfoPage(
                    title: 'About Soul Support',
                    message:
                        'Soul Support is your companion for mindful living, combining personalised routines, expert guidance, and community support.',
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            child: ListTile(
              leading: Icon(Icons.rule, color: primary),
              title: Text(
                l10n?.termsConditions ?? 'Terms & Conditions',
                style: const TextStyle(
                    color: Colors.black87, fontWeight: FontWeight.w600),
              ),
              trailing: const Icon(Icons.chevron_right, color: Colors.black54),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const _InfoPage(
                    title: 'Terms & Conditions',
                    message:
                        'By using Soul Support you agree to our community guidelines and consent to receive wellbeing-related updates.',
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            child: ListTile(
              leading: Icon(Icons.support_agent, color: primary),
              title: Text(
                l10n?.contactFeedback ?? 'Contact & Feedback',
                style: const TextStyle(
                    color: Colors.black87, fontWeight: FontWeight.w600),
              ),
              trailing: const Icon(Icons.chevron_right, color: Colors.black54),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const _InfoPage(
                    title: 'Contact & Feedback',
                    message:
                        'We would love to hear from you. Drop us a message at support@soulsupport.example for feedback or assistance.',
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _logout,
              child: Text(
                l10n?.logout ?? 'Logout',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: child,
    );
  }
}

class _LanguageSelector extends StatelessWidget {
  const _LanguageSelector({required this.current});

  final String current;

  @override
  Widget build(BuildContext context) {
    final languages = LanguageService.supportedLanguages;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: languages
            .map(
              (lang) => ListTile(
                title:
                    Text(lang, style: const TextStyle(color: Colors.black87)),
                trailing: current == lang
                    ? const Icon(Icons.check, color: Colors.teal)
                    : null,
                onTap: () => Navigator.pop(context, lang),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _AccountDetailRow extends StatelessWidget {
  const _AccountDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.black54,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: const TextStyle(color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoPage extends StatelessWidget {
  const _InfoPage({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: const Color(0xFF8B5FBF),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          style: const TextStyle(fontSize: 16, height: 1.5),
        ),
      ),
    );
  }
}
