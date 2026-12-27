import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../services/auth_token_store.dart';
import '../services/learning_progress_service.dart';
import '../screens/store/controllers/store_controller.dart';

enum UserRole { guest, student, teacher, admin }

/// Central authentication provider supporting BOTH:
/// 1. Email & Password via Backend Custom JWT (`/api/auth/custom-login`, `/api/auth/custom-register`)
/// 2. Google Sign-In via Firebase Auth synced with `/api/auth/login`
///
/// Restores active sessions on startup via `GET /api/auth/me`.
class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final ApiService _apiService = ApiService();

  UserRole _role = UserRole.guest;
  String? _userId;
  String _userName = 'Guest';
  String? _userEmail;
  String? _userPhotoUrl;
  bool _isLoading = false;
  bool _isInitialized = false;
  bool _isCustomJwtAuth = false;

  UserRole get role => _role;
  String? get userId => _userId ?? FirebaseAuth.instance.currentUser?.uid;
  String get effectiveUserId => userId ?? 'guest';
  String get userName => _userName;
  String? get userEmail => _userEmail;
  String? get userPhotoUrl => _userPhotoUrl;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  bool get isCustomJwtAuth => _isCustomJwtAuth;
  bool get isAuthenticated => _role != UserRole.guest;
  User? get user => FirebaseAuth.instance.currentUser;

  AuthProvider() {
    _initializeSession();
  }

  Future<void> _initializeSession() async {
    _isLoading = true;
    notifyListeners();

    try {
      // 1. Check persisted custom JWT first
      final savedJwt = await AuthTokenStore.getCustomJwt();
      if (savedJwt != null && savedJwt.isNotEmpty) {
        final profile = await _apiService.getMe(overrideToken: savedJwt);
        if (profile != null) {
          _applyBackendProfile(profile, isCustomJwt: true);
          _isInitialized = true;
          _isLoading = false;
          notifyListeners();
          _refreshUserScopedData();
          _attachFirebaseListener();
          return;
        } else {
          // Expired or invalid custom JWT — clear it
          await AuthTokenStore.clearCustomJwt();
        }
      }

      // 2. Otherwise check Firebase Auth session
      final fbUser = FirebaseAuth.instance.currentUser;
      if (fbUser != null) {
        await _syncFirebaseUser(fbUser);
      }
    } catch (e) {
      debugPrint('[AuthProvider] Session init error: $e');
    } finally {
      _isInitialized = true;
      _isLoading = false;
      notifyListeners();
      _attachFirebaseListener();
    }
  }

  void _attachFirebaseListener() {
    FirebaseAuth.instance.authStateChanges().listen((User? fbUser) async {
      // Do not overwrite an active custom JWT session when Firebase emits null
      if (_isCustomJwtAuth) return;

      if (fbUser == null) {
        _resetToGuest();
      } else {
        await _syncFirebaseUser(fbUser);
      }
    });
  }

  Future<void> _syncFirebaseUser(User fbUser) async {
    _isLoading = true;
    notifyListeners();

    try {
      final fbToken = await fbUser.getIdToken(false);
      Map<String, dynamic>? profile;
      if (fbToken != null && fbToken.isNotEmpty) {
        profile = await _apiService.loginWithFirebaseToken(fbToken)
            .timeout(const Duration(seconds: 15));
      }

      _userEmail = fbUser.email;
      _userPhotoUrl = fbUser.photoURL;

      if (profile != null) {
        _applyBackendProfile(profile, isCustomJwt: false, fallbackUser: fbUser);
      } else {
        _userId = fbUser.uid;
        _role = UserRole.student;
        _userName = fbUser.displayName ?? 'Student';
        _isCustomJwtAuth = false;
      }
      _refreshUserScopedData();
    } catch (e) {
      debugPrint('[AuthProvider] Firebase backend login failed, using Firebase profile: $e');
      _userId = fbUser.uid;
      _role = UserRole.student;
      _userName = fbUser.displayName ?? 'Student';
      _userEmail = fbUser.email;
      _userPhotoUrl = fbUser.photoURL;
      _isCustomJwtAuth = false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _applyBackendProfile(
    Map<String, dynamic> profile, {
    required bool isCustomJwt,
    User? fallbackUser,
  }) {
    _isCustomJwtAuth = isCustomJwt;
    _userId = (profile['user_id'] ?? profile['id'] ?? fallbackUser?.uid)?.toString();
    _userEmail = profile['email']?.toString() ?? fallbackUser?.email;
    _userName = (profile['name']?.toString().trim().isNotEmpty == true)
        ? profile['name'].toString().trim()
        : (fallbackUser?.displayName ?? 'Student');
    _userPhotoUrl = profile['profile_image']?.toString() ?? fallbackUser?.photoURL;

    final roleStr = (profile['role'] ?? 'student').toString().toLowerCase();
    if (roleStr == 'admin') {
      _role = UserRole.admin;
    } else if (roleStr == 'teacher') {
      _role = UserRole.teacher;
    } else {
      _role = UserRole.student;
    }
  }

  void _resetToGuest() {
    _role = UserRole.guest;
    _userId = null;
    _userName = 'Guest';
    _userEmail = null;
    _userPhotoUrl = null;
    _isCustomJwtAuth = false;
    _isLoading = false;
    notifyListeners();
  }

  void _refreshUserScopedData() {
    StoreController.instance.loadProducts();
    StoreController.instance.loadMyOrders();
    LearningProgressService.instance.loadForUser(effectiveUserId);
  }

  /// Google Sign-In via Firebase -> `POST /api/auth/login`
  Future<void> signInWithGoogle() async {
    _isLoading = true;
    notifyListeners();
    try {
      await AuthTokenStore.clearCustomJwt();
      _isCustomJwtAuth = false;
      final cred = await _authService.signInWithGoogle();
      if (cred?.user != null) {
        await _syncFirebaseUser(cred!.user!);
      }
    } catch (e) {
      debugPrint('[AuthProvider] Google sign in failed: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Email & Password Login via `POST /api/auth/custom-login`
  Future<void> signInWithEmailPassword(String email, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      final data = await _apiService.customLogin(
        email: email,
        password: password,
      );
      _applyBackendProfile(data, isCustomJwt: true);
      _refreshUserScopedData();
    } catch (e) {
      debugPrint('[AuthProvider] Email sign in failed: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Email & Password Sign Up via `POST /api/auth/custom-register`
  Future<void> signUpWithEmailPassword(
    String email,
    String password,
    String displayName, {
    String? phone,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final data = await _apiService.customRegister(
        name: displayName,
        email: email,
        password: password,
        phone: phone,
      );
      _applyBackendProfile(data, isCustomJwt: true);
      _refreshUserScopedData();
    } catch (e) {
      debugPrint('[AuthProvider] Email sign up failed: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Refreshes the current user's profile from `GET /api/auth/me`.
  Future<void> refreshProfile() async {
    final profile = await _apiService.getMe();
    if (profile != null) {
      _applyBackendProfile(
        profile,
        isCustomJwt: _isCustomJwtAuth,
        fallbackUser: FirebaseAuth.instance.currentUser,
      );
      notifyListeners();
    }
  }

  Future<String?> uploadProfilePhoto(List<int> imageBytes, String extension) async {
    try {
      final url = await _authService.uploadProfilePhoto(imageBytes, extension);
      _userPhotoUrl = url;
      notifyListeners();
      return url;
    } catch (e) {
      debugPrint('[AuthProvider] Profile photo upload failed: $e');
      return null;
    }
  }

  Future<void> logout() async {
    await AuthTokenStore.clearCustomJwt();
    try {
      await _authService.signOut();
    } catch (e) {
      debugPrint('[AuthProvider] Firebase signOut warning: $e');
    }
    StoreController.instance.clearUserSession();
    LearningProgressService.instance.clearSession();
    _resetToGuest();
  }
}
