import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/app_settings.dart';

/// Persistence Service for Central AppSettings using FlutterSecureStorage
class SettingsService {
  static final SettingsService instance = SettingsService._internal();
  SettingsService._internal();

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  static const String _keyThemeMode = 'edukkit_settings_theme_mode';
  static const String _keyLanguage = 'edukkit_settings_language';
  static const String _keyNotifications = 'edukkit_settings_notifications';
  static const String _keyEmailNotifications = 'edukkit_settings_email_notifications';
  static const String _keyPushNotifications = 'edukkit_settings_push_notifications';
  static const String _keyFontSize = 'edukkit_settings_font_size';

  /// Loads persisted settings from local storage or returns default AppSettings
  Future<AppSettings> loadSettings() async {
    try {
      final themeStr = await _storage.read(key: _keyThemeMode);
      final language = await _storage.read(key: _keyLanguage) ?? 'English';
      final notifStr = await _storage.read(key: _keyNotifications);
      final emailNotifStr = await _storage.read(key: _keyEmailNotifications);
      final pushNotifStr = await _storage.read(key: _keyPushNotifications);
      final fontSizeStr = await _storage.read(key: _keyFontSize);

      final themeMode = themeStr == 'dark' ? ThemeMode.dark : ThemeMode.light;
      final notificationsEnabled = notifStr == null ? true : (notifStr == 'true');
      final emailNotifications = emailNotifStr == null ? true : (emailNotifStr == 'true');
      final pushNotifications = pushNotifStr == null ? true : (pushNotifStr == 'true');
      final fontSizeScale = fontSizeStr != null ? (double.tryParse(fontSizeStr) ?? 1.0) : 1.0;

      return AppSettings(
        themeMode: themeMode,
        language: language,
        notificationsEnabled: notificationsEnabled,
        emailNotificationsEnabled: emailNotifications,
        pushNotificationsEnabled: pushNotifications,
        fontSizeScale: fontSizeScale,
      );
    } catch (e) {
      debugPrint('[SettingsService] Failed to load settings from storage ($e). Using defaults.');
      return const AppSettings();
    }
  }

  /// Persists full settings state
  Future<void> saveSettings(AppSettings settings) async {
    try {
      await _storage.write(
        key: _keyThemeMode,
        value: settings.themeMode == ThemeMode.dark ? 'dark' : 'light',
      );
      await _storage.write(key: _keyLanguage, value: settings.language);
      await _storage.write(
        key: _keyNotifications,
        value: settings.notificationsEnabled.toString(),
      );
      await _storage.write(
        key: _keyEmailNotifications,
        value: settings.emailNotificationsEnabled.toString(),
      );
      await _storage.write(
        key: _keyPushNotifications,
        value: settings.pushNotificationsEnabled.toString(),
      );
      await _storage.write(
        key: _keyFontSize,
        value: settings.fontSizeScale.toString(),
      );
    } catch (e) {
      debugPrint('[SettingsService] Failed to persist settings: $e');
    }
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    try {
      await _storage.write(
        key: _keyThemeMode,
        value: mode == ThemeMode.dark ? 'dark' : 'light',
      );
    } catch (e) {
      debugPrint('[SettingsService] saveThemeMode error: $e');
    }
  }

  Future<void> saveLanguage(String language) async {
    try {
      await _storage.write(key: _keyLanguage, value: language);
    } catch (e) {
      debugPrint('[SettingsService] saveLanguage error: $e');
    }
  }

  Future<void> saveNotifications(bool enabled) async {
    try {
      await _storage.write(key: _keyNotifications, value: enabled.toString());
    } catch (e) {
      debugPrint('[SettingsService] saveNotifications error: $e');
    }
  }

  Future<void> saveEmailNotifications(bool enabled) async {
    try {
      await _storage.write(key: _keyEmailNotifications, value: enabled.toString());
    } catch (e) {
      debugPrint('[SettingsService] saveEmailNotifications error: $e');
    }
  }

  Future<void> savePushNotifications(bool enabled) async {
    try {
      await _storage.write(key: _keyPushNotifications, value: enabled.toString());
    } catch (e) {
      debugPrint('[SettingsService] savePushNotifications error: $e');
    }
  }

  Future<void> saveFontSize(double scale) async {
    try {
      await _storage.write(key: _keyFontSize, value: scale.toString());
    } catch (e) {
      debugPrint('[SettingsService] saveFontSize error: $e');
    }
  }
}
