import 'package:flutter/material.dart';

/// Central Model for Edukkit App User & Device Settings
class AppSettings {
  final ThemeMode themeMode;
  final String language; // 'English', 'Malayalam'
  final bool notificationsEnabled;
  final bool emailNotificationsEnabled;
  final bool pushNotificationsEnabled;
  final double fontSizeScale; // 0.85 (Small), 1.0 (Medium), 1.15 (Large)

  const AppSettings({
    this.themeMode = ThemeMode.light,
    this.language = 'English',
    this.notificationsEnabled = true,
    this.emailNotificationsEnabled = true,
    this.pushNotificationsEnabled = true,
    this.fontSizeScale = 1.0,
  });

  bool get isDarkMode => themeMode == ThemeMode.dark;

  String get fontSizeLabel {
    if (fontSizeScale <= 0.88) return 'Small';
    if (fontSizeScale >= 1.12) return 'Large';
    return 'Medium';
  }

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? language,
    bool? notificationsEnabled,
    bool? emailNotificationsEnabled,
    bool? pushNotificationsEnabled,
    double? fontSizeScale,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      language: language ?? this.language,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      emailNotificationsEnabled:
          emailNotificationsEnabled ?? this.emailNotificationsEnabled,
      pushNotificationsEnabled:
          pushNotificationsEnabled ?? this.pushNotificationsEnabled,
      fontSizeScale: fontSizeScale ?? this.fontSizeScale,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'themeMode': themeMode == ThemeMode.dark ? 'dark' : 'light',
      'language': language,
      'notificationsEnabled': notificationsEnabled,
      'emailNotificationsEnabled': emailNotificationsEnabled,
      'pushNotificationsEnabled': pushNotificationsEnabled,
      'fontSizeScale': fontSizeScale,
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      themeMode: json['themeMode'] == 'dark' ? ThemeMode.dark : ThemeMode.light,
      language: json['language'] as String? ?? 'English',
      notificationsEnabled: json['notificationsEnabled'] as bool? ?? true,
      emailNotificationsEnabled:
          json['emailNotificationsEnabled'] as bool? ?? true,
      pushNotificationsEnabled:
          json['pushNotificationsEnabled'] as bool? ?? true,
      fontSizeScale: (json['fontSizeScale'] as num?)?.toDouble() ?? 1.0,
    );
  }
}
