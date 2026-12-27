import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Represents a student's real watch progress for a single video lesson.
class WatchedLessonProgress {
  final String courseId;
  final String courseTitle;
  final String courseThumbnail;
  final String instructor;
  final String lessonId;
  final String lessonTitle;
  final int lessonNumber;
  final int totalLessons;
  final double positionSeconds;
  final double durationSeconds;
  final bool isCompleted;
  final DateTime updatedAt;

  const WatchedLessonProgress({
    required this.courseId,
    required this.courseTitle,
    this.courseThumbnail = '',
    this.instructor = 'Edukkit Team',
    required this.lessonId,
    required this.lessonTitle,
    this.lessonNumber = 1,
    this.totalLessons = 1,
    required this.positionSeconds,
    required this.durationSeconds,
    this.isCompleted = false,
    required this.updatedAt,
  });

  String get key => '${courseId}_$lessonId';

  double get progressFraction {
    if (isCompleted) return 1.0;
    if (durationSeconds <= 0) return 0.0;
    return (positionSeconds / durationSeconds).clamp(0.0, 1.0);
  }

  int get progressPercent => (progressFraction * 100).round();

  /// True when the student has watched part of the video and left time remaining.
  bool get isInProgress => !isCompleted && positionSeconds >= 3.0 && progressFraction < 0.95;

  String get remainingTimeLabel {
    final remaining = (durationSeconds - positionSeconds).clamp(0.0, double.infinity).round();
    final mins = remaining ~/ 60;
    final secs = remaining % 60;
    if (mins <= 0) return '${secs}s left';
    return '${mins}m ${secs.toString().padLeft(2, '0')}s left';
  }

  Map<String, dynamic> toJson() => {
        'course_id': courseId,
        'course_title': courseTitle,
        'course_thumbnail': courseThumbnail,
        'instructor': instructor,
        'lesson_id': lessonId,
        'lesson_title': lessonTitle,
        'lesson_number': lessonNumber,
        'total_lessons': totalLessons,
        'position_seconds': positionSeconds,
        'duration_seconds': durationSeconds,
        'is_completed': isCompleted,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory WatchedLessonProgress.fromJson(Map<String, dynamic> json) {
    return WatchedLessonProgress(
      courseId: (json['course_id'] ?? '').toString(),
      courseTitle: (json['course_title'] ?? '').toString(),
      courseThumbnail: (json['course_thumbnail'] ?? '').toString(),
      instructor: (json['instructor'] ?? 'Edukkit Team').toString(),
      lessonId: (json['lesson_id'] ?? '').toString(),
      lessonTitle: (json['lesson_title'] ?? '').toString(),
      lessonNumber: (json['lesson_number'] as num?)?.toInt() ?? 1,
      totalLessons: (json['total_lessons'] as num?)?.toInt() ?? 1,
      positionSeconds: (json['position_seconds'] as num?)?.toDouble() ?? 0.0,
      durationSeconds: (json['duration_seconds'] as num?)?.toDouble() ?? 0.0,
      isCompleted: json['is_completed'] == true,
      updatedAt: DateTime.tryParse((json['updated_at'] ?? '').toString()) ?? DateTime.now(),
    );
  }
}

/// Tracks real per-user video watch progress locally (and ready for backend sync).
///
/// Continue Learning cards only appear when [latestInProgress] is non-null —
/// i.e., the user has actually started watching a lesson and left part remaining.
class LearningProgressService extends ChangeNotifier {
  static final LearningProgressService instance = LearningProgressService._internal();
  LearningProgressService._internal();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  String? _activeUserId;
  final Map<String, WatchedLessonProgress> _entries = {};

  String _storageKey(String userId) => 'edukkit_watch_progress_$userId';

  /// All recorded watched lessons ordered by most recently watched.
  List<WatchedLessonProgress> get allProgress {
    final list = _entries.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  /// Most recently watched unfinished lesson (for Continue Learning card), or `null` if none.
  WatchedLessonProgress? get latestInProgress {
    for (final entry in allProgress) {
      if (entry.isInProgress) return entry;
    }
    return null;
  }

  /// Count of distinct courses with at least one unfinished watched lesson.
  int get activeInProgressCourseCount =>
      _entries.values.where((e) => e.isInProgress).map((e) => e.courseId).toSet().length;

  /// Count of completed lessons for a given course.
  int completedLessonCountForCourse(String courseId) =>
      _entries.values.where((e) => e.courseId == courseId && e.isCompleted).length;

  /// Returns saved watch progress for a specific lesson if available.
  WatchedLessonProgress? getProgressForLesson(String courseId, String lessonId) {
    return _entries['${courseId}_$lessonId'];
  }

  /// Loads persisted watch progress for [userId].
  Future<void> loadForUser(String userId) async {
    final cleanId = userId.trim();
    if (cleanId.isEmpty || cleanId == 'guest') {
      clearSession();
      return;
    }
    _activeUserId = cleanId;
    _entries.clear();

    try {
      final raw = await _storage.read(key: _storageKey(cleanId));
      if (raw != null && raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              final entry = WatchedLessonProgress.fromJson(Map<String, dynamic>.from(item));
              if (entry.courseId.isNotEmpty && entry.lessonId.isNotEmpty) {
                _entries[entry.key] = entry;
              }
            }
          }
        }
      }
    } catch (e) {
      debugPrint('[LearningProgressService] Load error: $e');
    }

    notifyListeners();
  }

  /// Records/updates real playback progress for a lesson.
  Future<void> saveProgress({
    required String courseId,
    required String courseTitle,
    String courseThumbnail = '',
    String instructor = 'Edukkit Team',
    required String lessonId,
    required String lessonTitle,
    int lessonNumber = 1,
    int totalLessons = 1,
    required double positionSeconds,
    required double durationSeconds,
    bool? forceCompleted,
  }) async {
    if (courseId.trim().isEmpty || lessonId.trim().isEmpty) return;

    final completed = forceCompleted ??
        (durationSeconds > 0 && (positionSeconds / durationSeconds) >= 0.95);

    final entry = WatchedLessonProgress(
      courseId: courseId.trim(),
      courseTitle: courseTitle.trim(),
      courseThumbnail: courseThumbnail.trim(),
      instructor: instructor.trim().isEmpty ? 'Edukkit Team' : instructor.trim(),
      lessonId: lessonId.trim(),
      lessonTitle: lessonTitle.trim(),
      lessonNumber: lessonNumber,
      totalLessons: totalLessons > 0 ? totalLessons : 1,
      positionSeconds: positionSeconds.clamp(0.0, durationSeconds > 0 ? durationSeconds : positionSeconds),
      durationSeconds: durationSeconds,
      isCompleted: completed,
      updatedAt: DateTime.now(),
    );

    _entries[entry.key] = entry;
    notifyListeners();

    await _persist();
  }

  Future<void> _persist() async {
    final uid = _activeUserId;
    if (uid == null || uid.isEmpty || uid == 'guest') return;
    try {
      final encoded = jsonEncode(allProgress.map((e) => e.toJson()).toList());
      await _storage.write(key: _storageKey(uid), value: encoded);
    } catch (e) {
      debugPrint('[LearningProgressService] Persist error: $e');
    }
  }

  /// Clears in-memory state on logout (persisted per-user records stay scoped to that userId).
  void clearSession() {
    _activeUserId = null;
    _entries.clear();
    notifyListeners();
  }
}
