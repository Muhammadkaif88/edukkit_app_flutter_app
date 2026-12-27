import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/app_settings.dart';
import '../services/settings_service.dart';
import '../core/localization/app_localizations.dart';

/// Central Provider for Managing & Broadcasting App Settings across Edukkit App
class SettingsProvider extends ChangeNotifier {
  AppSettings _settings = const AppSettings();
  bool _isInitialized = false;

  final SettingsService _service = SettingsService.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  SettingsProvider() {
    _init();
  }

  bool get isInitialized => _isInitialized;
  AppSettings get settings => _settings;
  ThemeMode get themeMode => _settings.themeMode;
  bool get isDarkMode => _settings.isDarkMode;
  String get language => _settings.language;
  bool get notificationsEnabled => _settings.notificationsEnabled;
  bool get emailNotificationsEnabled => _settings.emailNotificationsEnabled;
  bool get pushNotificationsEnabled => _settings.pushNotificationsEnabled;
  double get fontSizeScale => _settings.fontSizeScale;
  String get fontSizeLabel => _settings.fontSizeLabel;

  /// Helper to translate key based on current selected language
  String tr(String key) => AppLocalizations.t(key, _settings.language);

  Future<void> _init() async {
    _settings = await _service.loadSettings();
    _isInitialized = true;
    notifyListeners();
  }

  /// 1. Toggle Dark Mode (Immediate UI update + Persistence)
  Future<void> toggleDarkMode(bool isDark) async {
    final mode = isDark ? ThemeMode.dark : ThemeMode.light;
    _settings = _settings.copyWith(themeMode: mode);
    notifyListeners();
    await _service.saveThemeMode(mode);
  }

  /// 2. Set Language ('English', 'Malayalam')
  Future<void> setLanguage(String newLanguage) async {
    if (_settings.language == newLanguage) return;
    _settings = _settings.copyWith(language: newLanguage);
    notifyListeners();
    await _service.saveLanguage(newLanguage);
  }

  /// 3. Master Notification Switch
  Future<void> setNotificationsEnabled(bool enabled) async {
    _settings = _settings.copyWith(notificationsEnabled: enabled);
    notifyListeners();
    await _service.saveNotifications(enabled);
  }

  /// 4. Email Notification Preference
  Future<void> setEmailNotificationsEnabled(bool enabled) async {
    _settings = _settings.copyWith(emailNotificationsEnabled: enabled);
    notifyListeners();
    await _service.saveEmailNotifications(enabled);
  }

  /// 5. Push Notification with Permission Handling
  Future<void> setPushNotificationsEnabled(
    bool enabled, [
    BuildContext? context,
  ]) async {
    if (enabled) {
      try {
        final messaging = FirebaseMessaging.instance;
        final settings = await messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );

        if (settings.authorizationStatus == AuthorizationStatus.authorized ||
            settings.authorizationStatus == AuthorizationStatus.provisional) {
          _settings = _settings.copyWith(pushNotificationsEnabled: true);
          notifyListeners();
          await _service.savePushNotifications(true);
        } else {
          _settings = _settings.copyWith(pushNotificationsEnabled: false);
          notifyListeners();
          await _service.savePushNotifications(false);
          if (context != null && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Notifications are disabled on this device. Enable permissions in System Settings.',
                ),
                backgroundColor: Color(0xFFE65100),
                duration: Duration(seconds: 3),
              ),
            );
          }
        }
      } catch (e) {
        debugPrint('[SettingsProvider] Push notification error: $e');
        _settings = _settings.copyWith(pushNotificationsEnabled: enabled);
        notifyListeners();
        await _service.savePushNotifications(enabled);
      }
    } else {
      _settings = _settings.copyWith(pushNotificationsEnabled: false);
      notifyListeners();
      await _service.savePushNotifications(false);
    }
  }

  /// 6. Font Size Scale (0.85 = Small, 1.0 = Medium, 1.15 = Large)
  Future<void> setFontSize(double scale) async {
    // Normalize to discrete thresholds
    double normalizedScale = 1.0;
    if (scale <= 0.9) {
      normalizedScale = 0.85;
    } else if (scale >= 1.1) {
      normalizedScale = 1.15;
    } else {
      normalizedScale = 1.0;
    }

    _settings = _settings.copyWith(fontSizeScale: normalizedScale);
    notifyListeners();
    await _service.saveFontSize(normalizedScale);
  }

  /// 7. Google Account Linking Integration
  Future<bool> linkGoogleAccount(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in first to link your Google account.'),
          backgroundColor: Color(0xFFE65100),
        ),
      );
      return false;
    }

    // Check if already linked
    final isAlreadyLinked = user.providerData.any(
      (p) => p.providerId == 'google.com',
    );
    if (isAlreadyLinked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Google account is already linked!'),
          backgroundColor: Color(0xFF2E7D32),
        ),
      );
      return true;
    }

    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return false; // user cancelled

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      await user.linkWithCredential(credential);

      notifyListeners();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Google account (${googleUser.email}) linked successfully! 🎉'),
            backgroundColor: const Color(0xFF2E7D32),
          ),
        );
      }
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint('[SettingsProvider] linkGoogleAccount error: ${e.code}');
      if (context.mounted) {
        String msg = 'Failed to link Google account.';
        if (e.code == 'credential-already-in-use') {
          msg = 'This Google account is already registered with another user.';
        } else if (e.code == 'provider-already-linked') {
          msg = 'Google account is already linked.';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: const Color(0xFFC62828),
          ),
        );
      }
      return false;
    } catch (e) {
      debugPrint('[SettingsProvider] linkGoogleAccount general error: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to connect with Google. Please try again.'),
            backgroundColor: Color(0xFFC62828),
          ),
        );
      }
      return false;
    }
  }
}
