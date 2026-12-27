import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../../core/core.dart';
import '../../models/course_model.dart';
import '../../models/course_video.dart';
import '../../models/lesson_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_token_store.dart';
import '../../services/learning_progress_service.dart';
import '../../services/video_service.dart';
import 'course_detail_screen.dart';


/// EDUKKIT — VIDEO LESSON PLAYER SCREEN WITH BUNNY STREAM TEST INTEGRATION
///
/// Features:
/// - Provider-independent video streaming (Bunny Stream, Direct, Vimeo/VdoCipher future-ready).
/// - Android FLAG_SECURE window protection and iOS screen capture mitigation.
/// - Full playback controls: Play, Pause, Seek, Speed, Fullscreen, and Lesson completion.
/// - Responsive design (320px–412px mobile & tablet/desktop 2-column layout).
class LessonPlayerScreen extends StatefulWidget {
  final String courseTitle;
  final String initialLessonTitle;
  final List<dynamic> lessons; // Accepts List<LessonModel> or List<Map<String, dynamic>>
  final CourseModel? course;

  const LessonPlayerScreen({
    super.key,
    required this.courseTitle,
    required this.initialLessonTitle,
    required this.lessons,
    this.course,
  });

  @override
  State<LessonPlayerScreen> createState() => _LessonPlayerScreenState();
}

class _LessonPlayerScreenState extends State<LessonPlayerScreen> {
  late List<LessonModel> _unifiedLessons;
  late int _currentLessonIndex;

  // Video Streaming Controller & State
  VideoPlayerController? _videoController;
  bool _isVideoLoading = false;
  bool _hasVideoError = false;
  bool _isOfflineError = false;
  String? _videoErrorMessage;
  VideoPlaybackInfo? _currentPlaybackInfo;

  bool _isPlaying = false;
  double _progressSeconds = 0.0;
  double _totalSeconds = 165.0; // Default fallback duration
  double _lastSavedProgressSeconds = 0.0;
  double _playbackSpeed = 1.0;
  bool _isSaved = false;
  int _activeTabIndex = 0; // 0: Overview, 1: Notes, 2: Circuit Diagram, 3: Resources, 4: Q&A
  final Set<int> _completedLessonIndices = {};
  final List<String> _userAddedNotes = [];

  // Security Management
  final SecureWindowManager _secureWindow = SecureWindowManager();
  final DrmLicenseService _drmService = DrmLicenseService();
  final OfflineLearningManager _offlineManager = OfflineLearningManager();
  StreamSubscription<bool>? _captureSubscription;
  bool _isScreenCaptured = false;
  SecurityState _securityState = SecurityState.loading;
  PlaybackEntitlement? _currentEntitlement;
  SecurityState get securityState => _securityState;
  PlaybackEntitlement? get currentEntitlement => _currentEntitlement;

  final List<Map<String, String>> _qnaThreads = [];
  final TextEditingController _qnaController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _normalizeLessons();
    _initSecurity();
    _initVideoPlayerForLesson(_currentLesson);
  }

  Future<void> _initSecurity() async {
    _secureWindow.initialize();
    await _secureWindow.enableSecureWindow();
    await _offlineManager.initialize();

    // Listen to iOS screen capture / recording changes
    _captureSubscription = _secureWindow.onScreenCaptureChanged.listen((isCaptured) {
      if (mounted) {
        setState(() {
          _isScreenCaptured = isCaptured;
          if (isCaptured && _isPlaying) {
            _videoController?.pause();
            _isPlaying = false;
            _securityState = SecurityState.screenCaptureDetected;
          }
        });
      }
    });

    _authorizeCurrentLesson();
  }

  Future<void> _authorizeCurrentLesson() async {
    final lesson = _currentLesson;
    setState(() => _securityState = SecurityState.loading);

    try {
      final uid = mounted ? context.read<AuthProvider>().effectiveUserId : 'guest';
      final entitlement = await _drmService.requestPlaybackAuthorization(
        userId: uid,
        courseId: widget.course?.id ?? '0',
        lessonId: lesson.id ?? '${lesson.number}',
        isFreePreview: lesson.isFreePreview,
      );

      if (mounted) {
        setState(() {
          _currentEntitlement = entitlement;
          if (lesson.isLocked && !entitlement.isAuthorized) {
            _securityState = SecurityState.locked;
          } else if (entitlement.isFreePreview) {
            _securityState = SecurityState.freePreview;
          } else if (entitlement.isAuthorized) {
            _securityState = SecurityState.authorized;
          } else {
            _securityState = SecurityState.licenseError;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _securityState = SecurityState.error);
      }
    }
  }

  /// Persists current video watch position to [LearningProgressService].
  void _persistWatchProgress({bool? forceCompleted}) {
    final controller = _videoController;
    if (controller == null || !controller.value.isInitialized) return;
    final pos = controller.value.position.inMilliseconds / 1000.0;
    final dur = controller.value.duration.inMilliseconds / 1000.0;
    if (dur <= 0) return;
    if (pos < 3.0 && forceCompleted != true) return;

    final lesson = _currentLesson;
    _lastSavedProgressSeconds = pos;
    LearningProgressService.instance.saveProgress(
      courseId: widget.course?.id ?? lesson.courseId ?? '',
      courseTitle: widget.course?.title ?? widget.courseTitle,
      courseThumbnail: widget.course?.thumbnailUrl ?? '',
      instructor: widget.course?.instructor ?? 'Edukkit Team',
      lessonId: lesson.id ?? '${lesson.number}',
      lessonTitle: lesson.title,
      lessonNumber: lesson.number,
      totalLessons: _unifiedLessons.length,
      positionSeconds: pos,
      durationSeconds: dur,
      forceCompleted: forceCompleted,
    );
  }

  /// Initializes the video player with Bunny Stream / configured provider
  Future<void> _initVideoPlayerForLesson(LessonModel lesson) async {
    // Save progress of previously active video before switching
    _persistWatchProgress();
    _lastSavedProgressSeconds = 0.0;

    // Detach and dispose previous controller
    if (_videoController != null) {
      _videoController!.removeListener(_videoListener);
      final oldController = _videoController!;
      _videoController = null;
      await oldController.dispose();
    }

    if (lesson.isLocked && !_isLessonDownloaded(lesson)) {
      if (mounted) {
        setState(() {
          _isVideoLoading = false;
          _hasVideoError = false;
          _isPlaying = false;
        });
      }
      return;
    }

    if (mounted) {
      setState(() {
        _isVideoLoading = true;
        _hasVideoError = false;
        _isOfflineError = false;
        _videoErrorMessage = null;
        _isPlaying = false;
        _progressSeconds = 0.0;
        _totalSeconds = _parseDurationToSeconds(lesson.duration);
      });
    }

    try {
      // 1. Check if lesson already carries a direct playable http(s) URL
      String? resolvedUrl;
      if (lesson.videoUrl.startsWith('http://') || lesson.videoUrl.startsWith('https://')) {
        resolvedUrl = lesson.videoUrl;
      } else if (lesson.video?.directUrl != null &&
          (lesson.video!.directUrl!.startsWith('http://') ||
              lesson.video!.directUrl!.startsWith('https://'))) {
        resolvedUrl = lesson.video!.directUrl;
      }

      // 2. Otherwise request a Bunny Stream signed_url from backend video.py
      if (resolvedUrl == null || resolvedUrl.isEmpty) {
        final parsedLessonId = int.tryParse(lesson.id ?? '');
        if (parsedLessonId != null) {
          final api = ApiService();
          final hasAuth = await AuthTokenStore.hasActiveSession();
          Map<String, dynamic> tokenRes;

          if (hasAuth) {
            tokenRes = await api.getVideoToken(parsedLessonId);
          } else if (lesson.isFreePreview) {
            tokenRes = await api.getPreviewVideoToken(parsedLessonId);
          } else {
            tokenRes = {'requires_purchase': true, 'error': 'Please sign in to watch this lesson.'};
          }

          final signed = (tokenRes['signed_url'] ??
                  tokenRes['playback_url'] ??
                  tokenRes['video_url'] ??
                  tokenRes['url'])
              ?.toString()
              .trim();

          if (signed != null && signed.startsWith('http')) {
            resolvedUrl = signed;
          } else {
            final isNotUploaded = tokenRes['not_uploaded'] == true ||
                tokenRes['status_code'] == 404;
            final requiresPurchase = tokenRes['requires_purchase'] == true ||
                tokenRes['status_code'] == 403;
            if (mounted) {
              setState(() {
                _isVideoLoading = false;
                _hasVideoError = false;
                _videoController = null;
                if (requiresPurchase) {
                  _securityState = SecurityState.locked;
                  _videoErrorMessage =
                      tokenRes['error']?.toString() ?? 'Purchase this course to unlock this lesson.';
                } else if (isNotUploaded) {
                  _videoErrorMessage =
                      'Video lesson will be available soon. Check back shortly!';
                } else {
                  _hasVideoError = true;
                  _videoErrorMessage =
                      tokenRes['error']?.toString() ?? 'Unable to load this video.';
                }
              });
            }
            return;
          }
        }
      }

      late final VideoPlaybackInfo playbackInfo;
      if (resolvedUrl != null && resolvedUrl.isNotEmpty) {
        final isHls = resolvedUrl.contains('.m3u8');
        playbackInfo = VideoPlaybackInfo(
          playbackUrl: resolvedUrl,
          thumbnailUrl: lesson.thumbnailUrl.isNotEmpty ? lesson.thumbnailUrl : null,
          streamType: isHls ? VideoStreamType.hls : VideoStreamType.mp4,
          title: lesson.title,
          duration: lesson.duration,
          provider: VideoProviderType.bunny,
          videoId: lesson.id ?? '${lesson.number}',
        );
      } else {
        if (mounted) {
          setState(() {
            _isVideoLoading = false;
            _hasVideoError = false;
            _videoController = null;
            _videoErrorMessage = 'Video lesson will be available soon. Check back shortly!';
          });
        }
        return;
      }

      _currentPlaybackInfo = playbackInfo;

      final uri = Uri.parse(playbackInfo.playbackUrl);
      final controller = VideoPlayerController.networkUrl(
        uri,
        httpHeaders: playbackInfo.httpHeaders,
      );

      await controller.initialize();
      controller.addListener(_videoListener);
      await controller.setPlaybackSpeed(_playbackSpeed);

      final dur = controller.value.duration.inMilliseconds / 1000.0;
      final saved = LearningProgressService.instance.getProgressForLesson(
        widget.course?.id ?? lesson.courseId ?? '',
        lesson.id ?? '${lesson.number}',
      );
      if (saved != null &&
          saved.isInProgress &&
          saved.positionSeconds > 2.0 &&
          (dur <= 0 || saved.positionSeconds < dur - 2.0)) {
        await controller.seekTo(Duration(seconds: saved.positionSeconds.round()));
        _lastSavedProgressSeconds = saved.positionSeconds;
      }

      if (mounted) {
        setState(() {
          _videoController = controller;
          _isVideoLoading = false;
          _hasVideoError = false;
          if (dur > 0) {
            _totalSeconds = dur;
          }
          if (saved != null && saved.isInProgress) {
            _progressSeconds = saved.positionSeconds;
          }
        });
      }
    } catch (e) {
      // Attempt fallback URL if primary stream URL fails (e.g. progressive MP4 test stream)
      if (_currentPlaybackInfo?.fallbackUrl != null && mounted) {
        try {
          final fallbackUri = Uri.parse(_currentPlaybackInfo!.fallbackUrl!);
          final fallbackController = VideoPlayerController.networkUrl(
            fallbackUri,
            httpHeaders: _currentPlaybackInfo!.httpHeaders,
          );
          await fallbackController.initialize();
          fallbackController.addListener(_videoListener);
          await fallbackController.setPlaybackSpeed(_playbackSpeed);

          if (mounted) {
            setState(() {
              _videoController = fallbackController;
              _isVideoLoading = false;
              _hasVideoError = false;
              final dur = fallbackController.value.duration.inMilliseconds / 1000.0;
              if (dur > 0) {
                _totalSeconds = dur;
              }
            });
            return;
          }
        } catch (_) {}
      }

      if (mounted) {
        final errStr = e.toString().toLowerCase();
        final isOffline = errStr.contains('socketexception') ||
            errStr.contains('network') ||
            errStr.contains('connection') ||
            errStr.contains('offline') ||
            errStr.contains('timed out');

        setState(() {
          _isVideoLoading = false;
          _hasVideoError = true;
          _isOfflineError = isOffline;
          _videoErrorMessage = isOffline
              ? "You're offline. Connect to the internet and try again."
              : "Unable to load this video.";
        });
      }
    }
  }

  void _videoListener() {
    if (_videoController == null || !mounted) return;
    final value = _videoController!.value;

    final pos = value.position.inMilliseconds / 1000.0;
    final dur = value.duration.inMilliseconds / 1000.0;
    final isPlaying = value.isPlaying;

    // Check completion condition
    final isFinished = dur > 0 && (pos >= dur - 0.5 || value.position >= value.duration);
    if (isFinished && !_completedLessonIndices.contains(_currentLessonIndex)) {
      _persistWatchProgress(forceCompleted: true);
      setState(() {
        _completedLessonIndices.add(_currentLessonIndex);
      });
    } else if (dur > 0 && pos >= 3.0 && (pos - _lastSavedProgressSeconds).abs() >= 5.0) {
      _persistWatchProgress();
    } else if (!isPlaying && _isPlaying && pos >= 3.0) {
      _persistWatchProgress();
    }

    if (mounted) {
      setState(() {
        _progressSeconds = pos;
        if (dur > 0) {
          _totalSeconds = dur;
        }
        _isPlaying = isPlaying;
      });
    }
  }

  void _normalizeLessons() {
    if (widget.lessons.isEmpty) {
      _unifiedLessons = [
        const LessonModel(
          number: 1,
          title: 'Introduction to Robotics',
          duration: '02:45',
          level: 'Beginner',
          type: 'Video Lesson',
          isFreePreview: true,
          isLocked: false,
          isCompleted: true,
          assetThumbnail: 'assets/images/courses/featured_course_banner_artwork.png',
        )
      ];
    } else {
      _unifiedLessons = widget.lessons.map((item) {
        if (item is LessonModel) {
          return item;
        } else if (item is Map<String, dynamic>) {
          return LessonModel(
            number: (item['number'] as num?)?.toInt() ?? 1,
            title: item['title'] ?? 'Lesson',
            duration: item['duration'] ?? '05:00',
            level: item['level'] ?? 'Beginner',
            type: item['type'] ?? 'Video Lesson',
            isFreePreview: item['isFreePreview'] ?? item['is_free_preview'] ?? false,
            isLocked: item['isLocked'] ?? item['is_locked'] ?? true,
            isCompleted: item['isCompleted'] ?? item['is_completed'] ?? false,
            videoUrl: item['videoUrl'] ?? item['video_url'] ?? '',
            assetThumbnail: item['assetThumbnail'] ?? item['asset_thumbnail'] ?? 'assets/images/courses/electronics_board_3d.png',
          );
        }
        return const LessonModel(
          number: 1,
          title: 'Lesson',
          duration: '05:00',
        );
      }).toList();
    }

    final foundIndex = _unifiedLessons.indexWhere(
      (l) => l.title.toLowerCase().trim() == widget.initialLessonTitle.toLowerCase().trim(),
    );
    _currentLessonIndex = foundIndex != -1 ? foundIndex : 0;
  }

  LessonModel get _currentLesson => _unifiedLessons[_currentLessonIndex];

  void _onSelectLesson(int index) {
    if (index < 0 || index >= _unifiedLessons.length) return;
    final target = _unifiedLessons[index];
    if (target.isLocked && !_isLessonDownloaded(target)) {
      _showEnrollmentPrompt(target);
    } else {
      setState(() {
        _currentLessonIndex = index;
        _isPlaying = false;
        _progressSeconds = 0.0;
        _totalSeconds = _parseDurationToSeconds(target.duration);
      });
      _authorizeCurrentLesson();
      _initVideoPlayerForLesson(target);
    }
  }

  bool _isLessonDownloaded(LessonModel lesson) {
    final courseId = widget.course?.id ?? 'course_robotics_01';
    return _offlineManager.isLessonDownloaded(courseId, lesson.number);
  }

  double _parseDurationToSeconds(String durationStr) {
    try {
      final parts = durationStr.split(':');
      if (parts.length == 2) {
        return (int.parse(parts[0]) * 60 + int.parse(parts[1])).toDouble();
      }
    } catch (_) {}
    return 165.0;
  }

  String _formatSeconds(double sec) {
    final total = sec.toInt();
    final minutes = (total ~/ 60).toString().padLeft(2, '0');
    final seconds = (total % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _togglePlayPause() {
    if (_isScreenCaptured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Screen recording is disabled for protected course lessons.'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }

    if (_currentLesson.isLocked && !_isLessonDownloaded(_currentLesson)) {
      _showEnrollmentPrompt(_currentLesson);
      return;
    }

    if (_videoController != null && _videoController!.value.isInitialized) {
      if (_videoController!.value.isPlaying) {
        _videoController!.pause();
      } else {
        _videoController!.play();
      }
    } else {
      // Re-init playback if needed
      _initVideoPlayerForLesson(_currentLesson);
    }
  }

  void _seekTo(double seconds) {
    if (_videoController != null && _videoController!.value.isInitialized) {
      _videoController!.seekTo(Duration(milliseconds: (seconds * 1000).toInt()));
    }
    setState(() => _progressSeconds = seconds);
  }

  void _cyclePlaybackSpeed() {
    setState(() {
      if (_playbackSpeed == 1.0) {
        _playbackSpeed = 1.25;
      } else if (_playbackSpeed == 1.25) {
        _playbackSpeed = 1.5;
      } else if (_playbackSpeed == 1.5) {
        _playbackSpeed = 2.0;
      } else if (_playbackSpeed == 2.0) {
        _playbackSpeed = 0.75;
      } else {
        _playbackSpeed = 1.0;
      }
    });

    _videoController?.setPlaybackSpeed(_playbackSpeed);

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Playback speed: ${_playbackSpeed}x'),
        duration: const Duration(seconds: 1),
        backgroundColor: const Color(0xFF4F46E5),
      ),
    );
  }




  void _showEnrollmentPrompt(LessonModel lesson) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 36),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: Color(0xFFEEF2FF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                color: Color(0xFF4F46E5),
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Locked Lesson 🔒',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Continue learning with the full course "${widget.courseTitle}". Unlock all 24 interactive video lessons, hands-on project guides, circuit schematics & hardware kit!',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF64748B),
                height: 1.45,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  if (widget.course != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CourseDetailScreen(course: widget.course!),
                      ),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Opening course enrollment details...'),
                        backgroundColor: Color(0xFF4F46E5),
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4F46E5),
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Unlock Full Course →',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

     void _showMoreMenu() {
    final lesson = _currentLesson;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.surfaceBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.bookmark_outline_rounded, color: Color(0xFF4F46E5)),
              title: Text(_isSaved ? 'Remove from Saved' : 'Save Lesson', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, color: context.textPrimary)),
              onTap: () {
                Navigator.pop(ctx);
                setState(() => _isSaved = !_isSaved);
              },
            ),
            ListTile(
              leading: const Icon(Icons.description_outlined, color: Color(0xFF4F46E5)),
              title: Text('Download Notes & Circuit Diagram', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, color: context.textPrimary)),
              subtitle: Text(
                'Includes schematics, pinout guides & code references',
                style: GoogleFonts.plusJakartaSans(fontSize: 11, color: context.textSecondary),
              ),
              onTap: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Downloading study materials...')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.smart_display_outlined, color: Color(0xFF4F46E5)),
              title: Text('Video Provider', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, color: context.textPrimary)),
              subtitle: Text(
                lesson.video != null
                    ? '${lesson.video!.provider.displayName} (ID: ${lesson.video!.providerVideoId})'
                    : 'Edukkit Stream Player',
                style: GoogleFonts.plusJakartaSans(fontSize: 11, color: context.textSecondary),
              ),
              onTap: () {
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.report_problem_outlined, color: Color(0xFFEF4444)),
              title: Text('Report Video Issue', style: GoogleFonts.plusJakartaSans(color: const Color(0xFFEF4444), fontWeight: FontWeight.w600)),
              onTap: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Thank you for reporting. Our team will review.')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }


  void _showAddNoteDialog() {
    final noteTextController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.surfaceBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Add Personal Note 📝',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 18, color: context.textPrimary),
        ),
        content: TextField(
          controller: noteTextController,
          maxLines: 4,
          style: GoogleFonts.plusJakartaSans(color: context.textPrimary),
          decoration: InputDecoration(
            hintText: 'Type your study note or reminder for this lesson...',
            hintStyle: GoogleFonts.plusJakartaSans(color: context.textSecondary),
            filled: true,
            fillColor: context.surfaceSubtleBg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: context.borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: context.borderColor),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: GoogleFonts.plusJakartaSans(color: context.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              final text = noteTextController.text.trim();
              if (text.isNotEmpty) {
                setState(() {
                  _userAddedNotes.add(text);
                });
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Note added successfully!'),
                    backgroundColor: Color(0xFF4F46E5),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4F46E5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('Save Note', style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _submitQuestion() {
    final text = _qnaController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _qnaThreads.insert(0, {
        'author': 'You (Learner)',
        'avatar': 'Y',
        'time': 'Just now',
        'question': text,
        'answer': 'Thanks for asking! Our Edukkit robotics instructor will reply to this thread shortly.',
      });
      _qnaController.clear();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Your question was posted successfully! 🚀'),
        backgroundColor: Color(0xFF4F46E5),
      ),
    );
  }

  @override
  void dispose() {
    _persistWatchProgress();
    _captureSubscription?.cancel();
    _videoController?.dispose();
    _qnaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.scaffoldBg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 800;

            if (isDesktop) {
              // ── DESKTOP / TABLET TWO-COLUMN LAYOUT ───────────────────
              return Column(
                children: [
                  _buildTopHeader(),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left Column: Video + Lesson Info + Tabs Content + Prev/Next Navigation
                        Expanded(
                          flex: 3,
                          child: ListView(
                            padding: const EdgeInsets.all(20),
                            children: [
                              _buildVideoPlayerCard(),
                              const SizedBox(height: 16),
                              _buildLessonInformation(),
                              const SizedBox(height: 20),
                              _buildContentTabsSystem(),
                              const SizedBox(height: 16),
                              _buildSelectedTabContent(),
                              const SizedBox(height: 24),
                              _buildPrevNextNavigationButtons(),
                            ],
                          ),
                        ),

                        // Right Column: Next Videos Playlist + Help Card
                        Expanded(
                          flex: 2,
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border(
                                left: BorderSide(color: context.borderColor, width: 1),
                              ),
                            ),
                            child: ListView(
                              padding: const EdgeInsets.all(20),
                              children: [
                                _buildNextVideosPlaylistSection(),
                                const SizedBox(height: 20),
                                _buildNeedHelpCard(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            } else {
              // ── MOBILE SINGLE-COLUMN LAYOUT ─────────────────────────
              return Column(
                children: [
                  _buildTopHeader(),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.only(bottom: 24),
                      children: [
                        // 1. VIDEO PLAYER
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                          child: _buildVideoPlayerCard(),
                        ),

                        const SizedBox(height: 14),

                        // 2. LESSON INFORMATION
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _buildLessonInformation(),
                        ),

                        const SizedBox(height: 18),

                        // 3. CONTENT TABS BAR
                        _buildContentTabsSystem(),

                        const SizedBox(height: 16),

                        // 4. SELECTED TAB CONTENT
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _buildSelectedTabContent(),
                        ),

                        const SizedBox(height: 24),

                        // 5. NEXT VIDEOS / LESSON PLAYLIST
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _buildNextVideosPlaylistSection(),
                        ),

                        const SizedBox(height: 16),

                        // 6. NEED HELP CARD
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _buildNeedHelpCard(),
                        ),

                        const SizedBox(height: 24),

                        // 7. PREVIOUS / NEXT LESSON BUTTONS
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _buildPrevNextNavigationButtons(),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }
          },
        ),
      ),
    );
  }

  // ── 1. TOP HEADER WIDGET ──────────────────────────────────────────────
  Widget _buildTopHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
      decoration: BoxDecoration(
        color: context.surfaceBg,
        border: Border(
          bottom: BorderSide(color: context.borderColor, width: 1),
        ),
      ),
      child: Row(
        children: [
          // Back Button
          IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, color: context.textPrimary, size: 19),
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 4),

          // Course & Lesson Titles
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.courseTitle,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: context.textPrimary,
                    letterSpacing: -0.3,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 1),
                Text(
                  _currentLesson.title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF4F46E5),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          const SizedBox(width: 4),

          // Right Actions: Save & More (⋯)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Save / Bookmark button
              InkWell(
                onTap: () {
                  setState(() => _isSaved = !_isSaved);
                  ScaffoldMessenger.of(context).clearSnackBars();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(_isSaved ? 'Saved to bookmarks!' : 'Removed from bookmarks'),
                      duration: const Duration(seconds: 1),
                      backgroundColor: const Color(0xFF4F46E5),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                        color: _isSaved ? const Color(0xFF4F46E5) : context.textSecondary,
                        size: 20,
                      ),
                      Text(
                        'Save',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _isSaved ? const Color(0xFF4F46E5) : context.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 6),

              // More button (⋯)
              InkWell(
                onTap: _showMoreMenu,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.more_horiz_rounded,
                        color: context.textSecondary,
                        size: 20,
                      ),
                      Text(
                        'More',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── 2. VIDEO PLAYER CARD WIDGET ───────────────────────────────────────
  Widget _buildVideoPlayerCard() {
    final lesson = _currentLesson;
    final isLocked = lesson.isLocked && !_isLessonDownloaded(lesson);
    final isInitialized = _videoController != null && _videoController!.value.isInitialized;
    final isBuffering = _videoController?.value.isBuffering ?? false;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 1. Base Video Surface / Thumbnail / State Views
              if (isLocked) ...[
                // Locked Thumbnail
                Image.asset(
                  lesson.assetThumbnail != null && lesson.assetThumbnail!.isNotEmpty
                      ? lesson.assetThumbnail!
                      : 'assets/images/courses/featured_course_banner_artwork.png',
                  fit: BoxFit.cover,
                  errorBuilder: (ctx, err, stack) => Image.asset(
                    'assets/images/courses/junior_automation.png',
                    fit: BoxFit.cover,
                  ),
                ),
              ] else if (_isVideoLoading) ...[
                // Clean Loading State
                Container(
                  color: const Color(0xFF0F172A),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 38,
                          height: 38,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: Color(0xFF4F46E5),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Loading lesson...',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else if (_hasVideoError) ...[
                // Clean Error / Offline State with Retry
                Container(
                  color: const Color(0xFF0F172A),
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _isOfflineError ? Icons.wifi_off_rounded : Icons.play_disabled_rounded,
                          color: const Color(0xFFF87171),
                          size: 38,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _videoErrorMessage ?? 'Unable to load this video.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton.icon(
                          onPressed: () => _initVideoPlayerForLesson(lesson),
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: Text(
                            'Retry',
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4F46E5),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else if (isInitialized) ...[
                // Actual Video Player Canvas
                Center(
                  child: AspectRatio(
                    aspectRatio: _videoController!.value.aspectRatio > 0
                        ? _videoController!.value.aspectRatio
                        : 16 / 9,
                    child: VideoPlayer(_videoController!),
                  ),
                ),
              ] else ...[
                // Video Coming Soon / Uploading State
                Container(
                  color: const Color(0xFF0F172A),
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: const Color(0xFF4F46E5).withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFF4F46E5).withValues(alpha: 0.3),
                              width: 1.5,
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.play_circle_outline_rounded,
                              color: Color(0xFF818CF8),
                              size: 28,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Video Lesson Coming Soon',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'The video for "${lesson.title}" will be available here shortly.',
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              // 2. Dark overlay gradient for video controls legibility
              if (!isLocked && !_isVideoLoading && !_hasVideoError)
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.45),
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.75),
                      ],
                    ),
                  ),
                ),

              // 3. Dynamic Watermarking Layer (Anti-Leak Deterrent)
              const DynamicWatermarkLayer(
                userIdentifier: 'Kaif',
                deviceIdSuffix: 'EDU-4821',
              ),

              // 4. Top Badges & Control Icons
              Positioned(
                top: 12,
                left: 12,
                right: 12,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Provider Badge / FREE PREVIEW / LOCKED
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _isLessonDownloaded(lesson)
                            ? const Color(0xFF10B981)
                            : (isLocked
                                ? const Color(0xFF1E293B)
                                : (lesson.video?.provider == VideoProviderType.bunny
                                    ? const Color(0xFFEA580C)
                                    : const Color(0xFF4F46E5))),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x33000000),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_isLessonDownloaded(lesson)) ...[
                            const Icon(Icons.offline_pin_rounded, size: 11, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(
                              'OFFLINE DRM',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ] else if (isLocked) ...[
                            const Icon(Icons.lock_rounded, size: 11, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(
                              'LOCKED',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ] else if (lesson.video?.provider == VideoProviderType.bunny) ...[
                            const Icon(Icons.play_circle_filled_rounded, size: 11, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(
                              'BUNNY STREAM',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ] else ...[
                            Text(
                              'FREE PREVIEW',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Player Top Settings & Fullscreen Icons
                    Row(
                      children: [
                        _buildPlayerIconButton(
                          icon: Icons.settings_outlined,
                          onTap: () {
                            final providerName = lesson.video?.provider.displayName ?? 'Edukkit Player';
                            final videoId = lesson.video?.providerVideoId ?? 'default';
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Provider: $providerName • Video ID: $videoId • Stream: HD'),
                                duration: const Duration(seconds: 2),
                                backgroundColor: const Color(0xFF4F46E5),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 8),
                        _buildPlayerIconButton(
                          icon: Icons.fullscreen_rounded,
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Toggled fullscreen video player'),
                                duration: Duration(seconds: 1),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // 5. Screen Capture Blackout Overlay (iOS Recording / AirPlay protection)
              if (_isScreenCaptured)
                Container(
                  color: Colors.black,
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.screen_lock_portrait_rounded, color: Color(0xFFEF4444), size: 40),
                        const SizedBox(height: 12),
                        Text(
                          'Protected Content',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Screen recording is disabled for protected course content.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else if (!isLocked && !_isVideoLoading && !_hasVideoError && isInitialized)
                // 6. Center Play/Pause or Buffering Spinner
                Center(
                  child: isBuffering
                      ? Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            shape: BoxShape.circle,
                          ),
                          child: const CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : InkWell(
                          onTap: _togglePlayPause,
                          customBorder: const CircleBorder(),
                          child: Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.55),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white.withValues(alpha: 0.8), width: 2),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x33000000),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                            child: Icon(
                              _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 36,
                            ),
                          ),
                        ),
                )
              else if (isLocked)
                // Lock Prompt
                Center(
                  child: InkWell(
                    onTap: () => _showEnrollmentPrompt(lesson),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white30),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.lock_outline_rounded, color: Colors.white, size: 36),
                          const SizedBox(height: 6),
                          Text(
                            'Locked Lesson',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Tap to unlock course',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // 7. Bottom Video Controls Bar
              if (!isLocked && !_isVideoLoading && !_hasVideoError && isInitialized)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Red Progress Slider
                      SliderTheme(
                        data: SliderThemeData(
                          trackHeight: 3,
                          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                          overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                          activeTrackColor: const Color(0xFFEF4444),
                          inactiveTrackColor: Colors.white30,
                          thumbColor: const Color(0xFFEF4444),
                          overlayColor: const Color(0x44EF4444),
                        ),
                        child: Slider(
                          value: _progressSeconds.clamp(0.0, _totalSeconds > 0 ? _totalSeconds : 1.0),
                          max: _totalSeconds > 0 ? _totalSeconds : 1.0,
                          onChanged: (val) {
                            _seekTo(val);
                          },
                        ),
                      ),

                      // Controls Row
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                        child: Row(
                          children: [
                            // Play/Pause button
                            InkWell(
                              onTap: _togglePlayPause,
                              child: Icon(
                                _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),

                            // Skip Next button
                            InkWell(
                              onTap: () {
                                if (_currentLessonIndex < _unifiedLessons.length - 1) {
                                  _onSelectLesson(_currentLessonIndex + 1);
                                }
                              },
                              child: const Icon(
                                Icons.skip_next_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),

                            // Volume button
                            InkWell(
                              onTap: () {
                                final currentVol = _videoController?.value.volume ?? 1.0;
                                final newVol = currentVol > 0 ? 0.0 : 1.0;
                                _videoController?.setVolume(newVol);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(newVol == 0 ? 'Muted' : 'Volume: 100%'),
                                    duration: const Duration(seconds: 1),
                                  ),
                                );
                              },
                              child: const Icon(
                                Icons.volume_up_rounded,
                                color: Colors.white,
                                size: 19,
                              ),
                            ),
                            const SizedBox(width: 12),

                            // Timestamp text (e.g. 01:24 / 02:45)
                            Text(
                              '${_formatSeconds(_progressSeconds)} / ${_formatSeconds(_totalSeconds)}',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),

                            const Spacer(),

                            // Playback Speed pill (1.0x)
                            InkWell(
                              onTap: _cyclePlaybackSpeed,
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white24,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${_playbackSpeed}x',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),

                            // Captions CC icon
                            InkWell(
                              onTap: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Captions enabled (English)'),
                                    duration: Duration(seconds: 1),
                                  ),
                                );
                              },
                              child: const Icon(
                                Icons.closed_caption_outlined,
                                color: Colors.white,
                                size: 19,
                              ),
                            ),
                            const SizedBox(width: 10),

                            // Fullscreen toggle button
                            InkWell(
                              onTap: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Toggled Fullscreen Mode'),
                                    duration: Duration(seconds: 1),
                                  ),
                                );
                              },
                              child: const Icon(
                                Icons.fullscreen_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );

  }

  Widget _buildPlayerIconButton({required IconData icon, required VoidCallback onTap}) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.5),
        shape: BoxShape.circle,
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.white, size: 16),
        padding: EdgeInsets.zero,
        onPressed: onTap,
      ),
    );
  }

  // ── 3. LESSON INFORMATION WIDGET ──────────────────────────────────────
  Widget _buildLessonInformation() {
    final lesson = _currentLesson;
    final isCompleted = _completedLessonIndices.contains(_currentLessonIndex);
    final isDownloaded = _isLessonDownloaded(lesson);
    final isDark = context.isDarkMode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                lesson.title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 17.5,
                  fontWeight: FontWeight.w800,
                  color: context.textPrimary,
                  letterSpacing: -0.3,
                  height: 1.25,
                ),
              ),
            ),
            if (isCompleted) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF052E16) : const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check_circle_rounded, color: Color(0xFF16A34A), size: 14),
                    const SizedBox(width: 4),
                    Text(
                      'Completed',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF16A34A),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),

        // Metadata Pills Row
        Row(
          children: [
            _buildMetaBadge(lesson.type.isNotEmpty ? lesson.type : 'Video Lesson', isDark ? context.surfaceSubtleBg : const Color(0xFFEEF2FF), const Color(0xFF4F46E5)),
            const SizedBox(width: 8),
            _buildMetaBadge(lesson.level.isNotEmpty ? lesson.level : 'Beginner', isDark ? context.surfaceSubtleBg : const Color(0xFFF1F5F9), context.textSecondary),
            const SizedBox(width: 8),
            _buildMetaBadge(lesson.duration, isDark ? context.surfaceSubtleBg : const Color(0xFFF1F5F9), context.textSecondary),
            if (isDownloaded) ...[
              const SizedBox(width: 8),
              _buildMetaBadge('Offline DRM Ready', isDark ? const Color(0xFF052E16) : const Color(0xFFDCFCE7), const Color(0xFF16A34A)),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildMetaBadge(String label, Color bg, Color text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: text,
        ),
      ),
    );
  }

  // ── 4. CONTENT TABS SYSTEM WIDGET ─────────────────────────────────────
  Widget _buildContentTabsSystem() {
    final tabs = [
      {'id': 0, 'label': 'Overview', 'icon': Icons.menu_book_rounded},
      {'id': 1, 'label': 'Notes', 'icon': Icons.description_outlined},
      {'id': 2, 'label': 'Circuit Diagram', 'icon': Icons.alt_route_rounded},
      {'id': 3, 'label': 'Resources', 'icon': Icons.folder_open_rounded},
      {'id': 4, 'label': 'Q&A', 'icon': Icons.chat_bubble_outline_rounded},
    ];

    return Container(
      height: 44,
      color: context.surfaceBg,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: tabs.map((tab) {
            final id = tab['id'] as int;
            final isSelected = _activeTabIndex == id;
            return Padding(
              padding: const EdgeInsets.only(right: 20),
              child: InkWell(
                onTap: () => setState(() => _activeTabIndex = id),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: isSelected ? const Color(0xFF4F46E5) : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        tab['icon'] as IconData,
                        size: 16,
                        color: isSelected ? const Color(0xFF4F46E5) : context.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        tab['label'] as String,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                          color: isSelected ? const Color(0xFF4F46E5) : context.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ── 5. SELECTED TAB CONTENT SWITCHER ──────────────────────────────────
  Widget _buildSelectedTabContent() {
    switch (_activeTabIndex) {
      case 0:
        return _buildOverviewTab();
      case 1:
        return _buildNotesTab();
      case 2:
        return _buildCircuitDiagramTab();
      case 3:
        return _buildResourcesTab();
      case 4:
        return _buildQnaTab();
      default:
        return _buildOverviewTab();
    }
  }

  // ── 6. OVERVIEW TAB VIEW ──────────────────────────────────────────────
  Widget _buildOverviewTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'What You\'ll Learn',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              _buildOverviewCheckItem('Introduction to the course and what we will build'),
              _buildOverviewCheckItem('Understanding the components used in robotics'),
              _buildOverviewCheckItem('How our robot kit & microcontrollers work'),
              _buildOverviewCheckItem('Safety tips and best practices for electronics'),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'About This Lesson',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'In this introductory lesson, we outline the fundamental concepts of robotics, hardware assembly, motor driver interfacing, and circuit safety. You will follow hands-on step-by-step instructions designed specifically for beginners.',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: context.textSecondary,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOverviewCheckItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 2),
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: context.isDarkMode ? context.surfaceSubtleBg : const Color(0xFFEEF2FF),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_rounded, size: 12, color: Color(0xFF4F46E5)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: context.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── 7. NOTES TAB VIEW ─────────────────────────────────────────────────
  Widget _buildNotesTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Lesson Notes',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
              ),
            ),
            TextButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Downloading Lesson Notes PDF...'),
                    backgroundColor: Color(0xFF4F46E5),
                  ),
                );
              },
              icon: const Icon(Icons.download_rounded, size: 15, color: Color(0xFF4F46E5)),
              label: Text(
                'Download PDF',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF4F46E5),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Key Points Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: context.isDarkMode ? context.surfaceSubtleBg : const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.assignment_turned_in_rounded, size: 16, color: Color(0xFF4F46E5)),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Key Points',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: context.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildBulletPoint('Robotics combines electronics, mechanics and programming into interactive builds.'),
              _buildBulletPoint('This course is designed specifically for absolute beginners.'),
              _buildBulletPoint('You will learn by doing practical projects with real hardware components.'),
              _buildBulletPoint('Always verify power connections before switching on battery power.'),
            ],
          ),
        ),

        // User Added Personal Notes
        if (_userAddedNotes.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.isDarkMode ? const Color(0xFF3B2D00) : const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: context.isDarkMode ? const Color(0xFF78350F) : const Color(0xFFFDE68A)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Personal Study Notes 📝',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: context.isDarkMode ? const Color(0xFFFDE68A) : const Color(0xFF92400E),
                  ),
                ),
                const SizedBox(height: 8),
                ..._userAddedNotes.map(
                  (note) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '• $note',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: context.isDarkMode ? const Color(0xFFFDE68A) : const Color(0xFF78350F),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 12),

        // Add Note Button
        OutlinedButton.icon(
          onPressed: _showAddNoteDialog,
          icon: const Icon(Icons.add_rounded, size: 16, color: Color(0xFF4F46E5)),
          label: Text(
            'Add Note',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF4F46E5),
            ),
          ),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Color(0xFFC7D2FE)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );
  }

  Widget _buildBulletPoint(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('• ', style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w900, color: const Color(0xFF4F46E5))),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: context.textPrimary,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── 8. CIRCUIT DIAGRAM TAB VIEW ───────────────────────────────────────
  Widget _buildCircuitDiagramTab() {
    final lesson = _currentLesson;
    final hasDiagram = lesson.circuitDiagramAsset != null || _currentLessonIndex <= 5;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Circuit Diagram',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
              ),
            ),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Downloading High-Res Schematic PNG...'),
                        backgroundColor: Color(0xFF4F46E5),
                      ),
                    );
                  },
                  icon: const Icon(Icons.download_rounded, size: 15, color: Color(0xFF4F46E5)),
                  label: Text('Download', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF4F46E5))),
                ),
                TextButton.icon(
                  onPressed: () => _showCircuitZoomDialog(),
                  icon: const Icon(Icons.zoom_in_rounded, size: 15, color: Color(0xFF4F46E5)),
                  label: Text('Zoom', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF4F46E5))),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Large Circuit Diagram Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.borderColor),
            boxShadow: [
              BoxShadow(
                color: context.isDarkMode ? const Color(0x28000000) : const Color(0x0A000000),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: hasDiagram
              ? Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        'assets/images/courses/electronics_board_3d.png',
                        height: 200,
                        width: double.infinity,
                        fit: BoxFit.contain,
                        errorBuilder: (ctx, err, stack) => Image.asset(
                          'assets/images/courses/iot_house_3d.png',
                          height: 200,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: context.surfaceSubtleBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.info_outline_rounded, size: 13, color: context.textSecondary),
                          const SizedBox(width: 6),
                          Text(
                            'Pinout: Arduino Uno ➔ L298N Motor Driver ➔ TT Motors',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: context.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.schema_outlined, size: 40, color: context.textSecondary),
                        const SizedBox(height: 8),
                        Text(
                          'Circuit diagram will be available for this lesson.',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: context.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  void _showCircuitZoomDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: context.surfaceBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Circuit Diagram Zoom', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 16, color: context.textPrimary)),
                  IconButton(icon: Icon(Icons.close_rounded, color: context.textPrimary), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              const SizedBox(height: 8),
              InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: Image.asset(
                  'assets/images/courses/electronics_board_3d.png',
                  fit: BoxFit.contain,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── 9. RESOURCES TAB VIEW ─────────────────────────────────────────────
  Widget _buildResourcesTab() {
    final resources = [
      {'title': 'Junior_Robotics_Lesson_1_Notes.pdf', 'type': 'PDF Notes', 'size': '2.4 MB', 'icon': Icons.picture_as_pdf_rounded, 'color': const Color(0xFFEF4444)},
      {'title': 'L298N_Arduino_Motor_Driver_Schematic.png', 'type': 'Circuit Diagram', 'size': '1.1 MB', 'icon': Icons.image_rounded, 'color': const Color(0xFF3B82F6)},
      {'title': 'Robotics_Motor_Control_Program.ino', 'type': 'Source Code', 'size': '45 KB', 'icon': Icons.code_rounded, 'color': const Color(0xFF10B981)},
      {'title': 'Hardware_Bill_of_Materials.xlsx', 'type': 'Project Files', 'size': '180 KB', 'icon': Icons.table_chart_rounded, 'color': const Color(0xFFF59E0B)},
      {'title': 'L298N_Dual_H_Bridge_Datasheet.pdf', 'type': 'Datasheet', 'size': '850 KB', 'icon': Icons.description_rounded, 'color': const Color(0xFF8B5CF6)},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Lesson Resources',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: context.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        ...resources.map(
          (res) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.borderColor),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: (res['color'] as Color).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(res['icon'] as IconData, color: res['color'] as Color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        res['title'] as String,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: context.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${res['type']} • ${res['size']}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.download_rounded, color: Color(0xFF4F46E5), size: 20),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Downloading ${res['title']}...'),
                        backgroundColor: const Color(0xFF4F46E5),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── 10. Q&A TAB VIEW ──────────────────────────────────────────────────
  Widget _buildQnaTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Have a question?',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: context.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Ask something about this lesson',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: context.textSecondary,
          ),
        ),
        const SizedBox(height: 12),

        // Input Field + Ask Button
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _qnaController,
                style: GoogleFonts.plusJakartaSans(fontSize: 13, color: context.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Type your doubt here...',
                  hintStyle: GoogleFonts.plusJakartaSans(color: context.textSecondary),
                  filled: true,
                  fillColor: context.cardBg,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: context.borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: context.borderColor),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: _submitQuestion,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4F46E5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
              child: Text(
                'Ask Now',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Discussion Thread List
        ..._qnaThreads.map(
          (thread) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 13,
                      backgroundColor: context.isDarkMode ? context.surfaceSubtleBg : const Color(0xFFEEF2FF),
                      child: Text(
                        thread['avatar']!,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF4F46E5),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      thread['author']!,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: context.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      thread['time']!,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Q: ${thread['question']}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: context.surfaceSubtleBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.school_rounded, size: 14, color: Color(0xFF4F46E5)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          thread['answer']!,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: context.textSecondary,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── 11. NEXT VIDEOS / LESSON PLAYLIST SECTION ────────────────────────
  Widget _buildNextVideosPlaylistSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Next Videos',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: context.isDarkMode ? context.surfaceSubtleBg : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${_completedLessonIndices.length} / ${_unifiedLessons.length}',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: context.textSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Vertical List of Lessons
        ...List.generate(_unifiedLessons.length, (index) {
          final lesson = _unifiedLessons[index];
          final isSelected = index == _currentLessonIndex;
          final isCompleted = _completedLessonIndices.contains(index);
          final isDownloaded = _isLessonDownloaded(lesson);

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? (context.isDarkMode ? const Color(0xFF2E236C) : const Color(0xFFEEF2FF))
                  : context.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected ? const Color(0xFF818CF8) : context.borderColor,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: InkWell(
              onTap: () => _onSelectLesson(index),
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    // Lesson Index Number
                    SizedBox(
                      width: 20,
                      child: Text(
                        '${lesson.number}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: isSelected ? const Color(0xFF4F46E5) : context.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Thumbnail with Small Play Overlay / Lock
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            lesson.assetThumbnail != null && lesson.assetThumbnail!.isNotEmpty
                                ? lesson.assetThumbnail!
                                : 'assets/images/courses/electronics_board_3d.png',
                            width: 64,
                            height: 44,
                            fit: BoxFit.cover,
                            errorBuilder: (ctx, err, stack) => Container(
                              width: 64,
                              height: 44,
                              color: context.surfaceSubtleBg,
                              child: Icon(Icons.play_circle_outline, size: 20, color: context.textSecondary),
                            ),
                          ),
                        ),
                        Container(
                          width: 64,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        // Small play icon overlay or lock
                        Icon(
                          isDownloaded
                              ? Icons.offline_pin_rounded
                              : (lesson.isLocked ? Icons.lock_rounded : Icons.play_arrow_rounded),
                          color: Colors.white,
                          size: 16,
                        ),
                      ],
                    ),

                    const SizedBox(width: 12),

                    // Lesson Title & Meta
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lesson.title,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12.5,
                              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                              color: isSelected ? const Color(0xFF818CF8) : context.textPrimary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isDownloaded
                                      ? (context.isDarkMode ? const Color(0xFF052E16) : const Color(0xFFDCFCE7))
                                      : (lesson.isLocked
                                          ? (context.isDarkMode ? context.surfaceSubtleBg : const Color(0xFFF1F5F9))
                                          : (context.isDarkMode ? const Color(0xFF1E1B4B) : const Color(0xFFEEF2FF))),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  isDownloaded
                                      ? 'OFFLINE'
                                      : (lesson.isLocked ? 'LOCKED' : 'FREE PREVIEW'),
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w800,
                                    color: isDownloaded
                                        ? const Color(0xFF16A34A)
                                        : (lesson.isLocked ? context.textSecondary : const Color(0xFF818CF8)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                lesson.duration,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: context.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Completed Indicator Checkmark
                    if (isCompleted)
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: context.isDarkMode ? const Color(0xFF052E16) : const Color(0xFFDCFCE7),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xFF16A34A),
                          size: 18,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        }),

        const SizedBox(height: 8),

        // View All Lessons Button
        InkWell(
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Showing all ${_unifiedLessons.length} lessons'),
                duration: const Duration(seconds: 1),
              ),
            );
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: context.isDarkMode ? context.surfaceSubtleBg : const Color(0xFFEEF2FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'View All Lessons →',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF4F46E5),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── 12. NEED HELP CARD WIDGET ─────────────────────────────────────────
  Widget _buildNeedHelpCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.borderColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Need Help? 🤔',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Stuck on something? Ask your doubt in Q&A section!',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: context.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: () => setState(() => _activeTabIndex = 4),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4F46E5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Ask Now',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Image.asset(
            'assets/images/courses/robot_featured_3d.png',
            width: 70,
            height: 70,
            fit: BoxFit.contain,
            errorBuilder: (ctx, err, stack) => const Icon(Icons.support_agent_rounded, size: 48, color: Color(0xFF4F46E5)),
          ),
        ],
      ),
    );
  }

  // ── 13. PREVIOUS / NEXT LESSON NAVIGATION BUTTONS ────────────────────
  Widget _buildPrevNextNavigationButtons() {
    final hasPrev = _currentLessonIndex > 0;
    final hasNext = _currentLessonIndex < _unifiedLessons.length - 1;
    final isDark = context.isDarkMode;

    return Row(
      children: [
        // Previous Lesson Button
        Expanded(
          child: SizedBox(
            height: 46,
            child: OutlinedButton(
              onPressed: hasPrev
                  ? () {
                      _onSelectLesson(_currentLessonIndex - 1);
                    }
                  : null,
              style: OutlinedButton.styleFrom(
                backgroundColor: hasPrev
                    ? (isDark ? context.surfaceSubtleBg : const Color(0xFFEEF2FF))
                    : (isDark ? context.cardBg : const Color(0xFFF1F5F9)),
                side: BorderSide(
                  color: hasPrev ? const Color(0xFF818CF8) : context.borderColor,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.arrow_back_rounded,
                    size: 16,
                    color: hasPrev ? (isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5)) : context.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Previous Lesson',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: hasPrev ? (isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5)) : context.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(width: 12),

        // Next Lesson Button
        Expanded(
          child: SizedBox(
            height: 46,
            child: ElevatedButton(
              onPressed: hasNext
                  ? () {
                      _onSelectLesson(_currentLessonIndex + 1);
                    }
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: hasNext ? const Color(0xFF4F46E5) : (isDark ? context.surfaceSubtleBg : const Color(0xFF94A3B8)),
                elevation: hasNext ? 2 : 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Next Lesson',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

