import 'package:flutter/material.dart';
import '../services/api_service.dart';

/// Manages the authenticated user's course entitlements (My Learning).
///
/// Fetches from /api/my-learning/ (backend-authoritative, JWT-protected).
/// The backend determines ownership — Flutter never stores isPurchased locally.
class EntitlementProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<Map<String, dynamic>> _ownedCourses = [];
  bool _isLoading = false;
  String? _error;

  List<Map<String, dynamic>> get ownedCourses => _ownedCourses;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Returns true if the user has an ACTIVE entitlement for the given course ID.
  /// This is for quick UI checks — for security-sensitive operations (video access),
  /// the backend always re-checks entitlements server-side.
  bool isOwned(int courseId) {
    return _ownedCourses.any(
      (c) => c['id'].toString() == courseId.toString() &&
             c['entitlement']?['status'] == 'ACTIVE',
    );
  }

  /// Fetches all courses the authenticated user owns.
  Future<void> fetchMyLearning() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _ownedCourses = await _apiService.getMyLearning();
    } catch (e) {
      _error = 'Could not load your courses. Please try again.';
      debugPrint('[EntitlementProvider] fetchMyLearning error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Checks if a specific course is accessible by the authenticated user.
  /// Returns: { is_free, is_owned, entitlement_status, price }
  Future<Map<String, dynamic>> checkCourseAccess(String courseId) async {
    try {
      return await _apiService.getCourseAccess(courseId);
    } catch (e) {
      debugPrint('[EntitlementProvider] checkCourseAccess error: $e');
      return {
        'is_free': false,
        'is_owned': false,
        'entitlement_status': 'NOT_PURCHASED',
      };
    }
  }

  /// Call after a successful payment to refresh entitlements.
  Future<void> refreshAfterPurchase() async {
    await fetchMyLearning();
  }

  /// Clears entitlements on logout.
  void clear() {
    _ownedCourses = [];
    _error = null;
    _isLoading = false;
    notifyListeners();
  }
}
