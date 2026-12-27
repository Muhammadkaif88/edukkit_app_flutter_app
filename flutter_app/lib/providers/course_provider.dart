import 'package:flutter/material.dart';
import '../models/course_model.dart';
import '../services/api_service.dart';

/// Provides the list of published courses fetched from the FastAPI backend.
///
/// Replaces the previously hardcoded `courses_data.dart` list.
/// CourseModel.fromJson() handles backend JSON mapping.
class CourseProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<CourseModel> _courses = [];
  bool _isLoading = false;
  String? _error;

  List<CourseModel> get courses => _courses;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Courses filtered by category
  List<CourseModel> coursesByCategory(String category) =>
      _courses.where((c) => c.category == category).toList();

  /// Fetches all published courses from the backend.
  /// Falls back to empty list on error — no hardcoded data.
  Future<void> fetchCourses({String? category}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final results = await _apiService.getCourses(category: category);
      _courses = results;
    } catch (e) {
      _error = 'Could not load courses. Please check your connection.';
      debugPrint('[CourseProvider] fetchCourses error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
