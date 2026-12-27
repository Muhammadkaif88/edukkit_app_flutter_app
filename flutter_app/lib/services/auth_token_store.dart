import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists and resolves the active authentication token for API requests.
///
/// Supports BOTH:
/// 1. Custom Email/Password JWT (`access_token` from `/api/auth/custom-login` or `/api/auth/custom-register`)
/// 2. Firebase ID Token (from Google Sign-In or Firebase Auth)
class AuthTokenStore {
  AuthTokenStore._();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _jwtKey = 'edukkit_custom_jwt_token';

  static String? _cachedJwt;
  static bool _loadedFromStorage = false;

  static Future<void> _ensureLoaded() async {
    if (_loadedFromStorage) return;
    try {
      _cachedJwt = await _storage.read(key: _jwtKey);
    } catch (e) {
      debugPrint('[AuthTokenStore] Storage read failed: $e');
    } finally {
      _loadedFromStorage = true;
    }
  }

  /// Saves a custom JWT `access_token` returned by `/api/auth/custom-login` or `/api/auth/custom-register`.
  static Future<void> saveCustomJwt(String token) async {
    final trimmed = token.trim();
    _cachedJwt = trimmed.isEmpty ? null : trimmed;
    _loadedFromStorage = true;
    try {
      if (_cachedJwt == null) {
        await _storage.delete(key: _jwtKey);
      } else {
        await _storage.write(key: _jwtKey, value: _cachedJwt);
      }
    } catch (e) {
      debugPrint('[AuthTokenStore] Storage write failed: $e');
    }
  }

  /// Returns the stored custom JWT if available.
  static Future<String?> getCustomJwt() async {
    await _ensureLoaded();
    return _cachedJwt;
  }

  /// Clears the stored custom JWT on logout or 401 expiry.
  static Future<void> clearCustomJwt() async {
    _cachedJwt = null;
    _loadedFromStorage = true;
    try {
      await _storage.delete(key: _jwtKey);
    } catch (e) {
      debugPrint('[AuthTokenStore] Storage delete failed: $e');
    }
  }

  /// Returns the currently active Bearer token (Custom JWT first, then Firebase ID token).
  static Future<String?> getActiveBearerToken({bool forceFirebaseRefresh = false}) async {
    await _ensureLoaded();
    if (_cachedJwt != null && _cachedJwt!.isNotEmpty) {
      return _cachedJwt;
    }
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final fbToken = await user.getIdToken(forceFirebaseRefresh);
        if (fbToken != null && fbToken.isNotEmpty) {
          return fbToken;
        }
      }
    } catch (e) {
      debugPrint('[AuthTokenStore] Could not fetch Firebase ID token: $e');
    }
    return null;
  }

  /// Synchronous check for whether any session (Custom JWT or Firebase) is currently active.
  static bool get hasActiveSessionSync {
    if (_cachedJwt != null && _cachedJwt!.isNotEmpty) return true;
    return FirebaseAuth.instance.currentUser != null;
  }

  /// Async check for whether any session (Custom JWT or Firebase) is currently active.
  static Future<bool> hasActiveSession() async {
    final token = await getActiveBearerToken();
    return token != null && token.isNotEmpty;
  }
}
