import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/core.dart';
import '../../models/course_model.dart';
import '../../services/api_service.dart';
import '../../services/learning_progress_service.dart';
import '../courses/course_playlist_screen.dart';
import '../courses/lesson_player_screen.dart';

/// Redesigned My Learning Screen for Edukkit
/// Matches the Edukkit design language (Plus Jakarta Sans, Indigo accents, theme-aware rounded cards)
class MyLearningScreen extends StatefulWidget {
  const MyLearningScreen({super.key});

  @override
  State<MyLearningScreen> createState() => _MyLearningScreenState();
}

class _MyLearningScreenState extends State<MyLearningScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  List<CourseModel> _enrolledCourses = [];
  int _selectedTabIndex = 0; // 0: Enrolled, 1: Saved Videos, 2: Notes, 3: Completed
  final Set<String> _bookmarkedLessons = {};

  @override
  void initState() {
    super.initState();
    _loadEnrolledCourses();
  }

  Future<void> _loadEnrolledCourses() async {
    try {
      // Fetch only courses this user is actually enrolled in.
      final raw = await _apiService.getMyLearning();
      if (mounted) {
        setState(() {
          _enrolledCourses = raw
              .map((json) {
                try {
                  return CourseModel.fromJson(json);
                } catch (_) {
                  return null;
                }
              })
              .whereType<CourseModel>()
              .toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  final List<Map<String, dynamic>> _recentlyWatched = [];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LearningProgressService.instance,
      builder: (context, _) {
        final inProgress = LearningProgressService.instance.latestInProgress;

        return Scaffold(
          backgroundColor: context.scaffoldBg,
          extendBody: true,
          body: SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. TOP HEADER
                  _buildTopHeader(),
                  const SizedBox(height: 20),

                  // 2. LEARNING SUMMARY CARDS (Side-by-Side)
                  _buildLearningSummaryRow(),
                  const SizedBox(height: 20),

                  // 3. MY LEARNING TABS
                  _buildTabs(),
                  const SizedBox(height: 24),

                  // 4. TAB CONTENTS
                  if (_selectedTabIndex == 0) ...[
                    // Continue Learning — ONLY shown when user has an unfinished watched video
                    if (inProgress != null) ...[
                      _buildContinueLearningSection(inProgress),
                      const SizedBox(height: 24),
                    ],
                    _buildYourCoursesSection(),
                    const SizedBox(height: 20),
                    _buildMotivationCard(),
                    const SizedBox(height: 24),
                    _buildRecentlyWatchedSection(),
                  ] else if (_selectedTabIndex == 1) ...[
                    // Saved Videos Tab
                    _buildSavedVideosTab(),
                  ] else if (_selectedTabIndex == 2) ...[
                    // Notes Tab
                    _buildNotesTab(),
                  ] else ...[
                    // Completed Tab
                    _buildCompletedTab(),
                  ],

                  // Safe bottom spacing so bottom navigation bar never covers content
                  const SizedBox(height: 140),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ── 1. TOP HEADER ──────────────────────────────────────────────────────────
  Widget _buildTopHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'My Learning',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'Keep learning, keep growing! 🚀',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: context.textSecondary,
              ),
            ),
          ],
        ),

        // Notification Bell Container
        Stack(
          clipBehavior: Clip.none,
          children: [
            InkWell(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('You have 3 new lesson updates!'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(22),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: context.circularButtonBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: context.borderColor, width: 1.5),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0C000000),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.notifications_outlined,
                  color: context.buttonIconColor,
                  size: 22,
                ),
              ),
            ),
            Positioned(
              right: 1,
              top: 1,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: const Text(
                  '3',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── 2. LEARNING SUMMARY CARDS ──────────────────────────────────────────────
  Widget _buildLearningSummaryRow() {
    final isDark = context.isDarkMode;
    final activeCount = LearningProgressService.instance.activeInProgressCourseCount;
    final totalCount = _enrolledCourses.length;

    return Row(
      children: [
        // Card 1: In-Progress Courses
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? context.cardBg : const Color(0xFFF5F3FF),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: isDark ? context.borderColor : const Color(0xFFEDE9FE), width: 1),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x06000000),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: isDark ? context.surfaceSubtleBg : const Color(0xFFEDE9FE),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_circle_fill_rounded,
                    color: Color(0xFF6366F1),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$activeCount',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: context.textPrimary,
                        ),
                      ),
                      Text(
                        'In Progress',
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
            ),
          ),
        ),
        const SizedBox(width: 12),

        // Card 2: Total Enrolled Courses
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? context.cardBg : const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: isDark ? context.borderColor : const Color(0xFFD1FAE5), width: 1),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x06000000),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: isDark ? context.surfaceSubtleBg : const Color(0xFFD1FAE5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.school_rounded,
                    color: Color(0xFF10B981),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$totalCount',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: context.textPrimary,
                        ),
                      ),
                      Text(
                        'Total Courses',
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
            ),
          ),
        ),
      ],
    );
  }

  // ── 3. MY LEARNING TABS ──────────────────────────────────────────────────
  Widget _buildTabs() {
    final tabs = ['Enrolled', 'Saved Videos', 'Notes', 'Completed'];
    final isDark = context.isDarkMode;

    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: isDark ? context.cardBg : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(22),
        border: isDark ? Border.all(color: context.borderColor) : null,
      ),
      padding: const EdgeInsets.all(3),
      child: Row(
        children: List.generate(tabs.length, (index) {
          final isSelected = _selectedTabIndex == index;

          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedTabIndex = index;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? (isDark ? context.surfaceSubtleBg : Colors.white)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(19),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: isDark ? const Color(0x28000000) : const Color(0x10000000),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  tabs[index],
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected
                        ? (isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5))
                        : context.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Future<void> _resumeWatchedLesson(WatchedLessonProgress item) async {
    final detailed = await _apiService.getCourseDetail(item.courseId);
    if (!mounted) return;
    if (detailed != null && detailed.lessons != null && detailed.lessons!.isNotEmpty) {
      final unlockedLessons =
          detailed.lessons!.map((l) => l.copyWith(isLocked: false)).toList();
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LessonPlayerScreen(
            courseTitle: detailed.title,
            initialLessonTitle: item.lessonTitle,
            lessons: unlockedLessons,
            course: detailed,
          ),
        ),
      );
      return;
    }

    // Fallback: open matching enrolled course playlist
    final matched = _enrolledCourses.where((c) => c.id == item.courseId).toList();
    if (matched.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => CoursePlaylistScreen(course: matched.first)),
      );
    }
  }

  // ── 4. CONTINUE LEARNING (Real Unfinished Watched Video) ──────────────────
  Widget _buildContinueLearningSection(WatchedLessonProgress item) {
    final hasNetThumb = item.courseThumbnail.startsWith('http://') ||
        item.courseThumbnail.startsWith('https://');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Continue Learning',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: context.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: context.cardBg,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: context.borderColor, width: 1),
            boxShadow: [
              BoxShadow(
                color: context.isDarkMode ? const Color(0x28000000) : const Color(0x0C000000),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Left Thumbnail
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  width: 96,
                  height: 96,
                  child: hasNetThumb
                      ? Image.network(
                          item.courseThumbnail,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _buildContinuePlaceholder(),
                        )
                      : _buildContinuePlaceholder(),
                ),
              ),
              const SizedBox(width: 12),

              // Right Course / Lesson Metadata & Resume Action
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.courseTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: context.textPrimary,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 3),

                    // Lesson title
                    Text(
                      item.lessonTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: context.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Progress text
                    Text(
                      '${item.progressPercent}% Completed • ${item.remainingTimeLabel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF4F46E5),
                      ),
                    ),
                    const SizedBox(height: 4),

                    // Real Progress Bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: item.progressFraction,
                        minHeight: 6,
                        backgroundColor: context.surfaceSubtleBg,
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF4F46E5)),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Lesson index & Resume CTA Button
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            'Lesson ${item.lessonNumber} / ${item.totalLessons}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: context.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () => _resumeWatchedLesson(item),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            height: 32,
                            width: 100,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFF4F46E5),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x204F46E5),
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(
                                  'Continue',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 13,
                                  color: Colors.white,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildContinuePlaceholder() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF4F46E5), Color(0xFF3B82F6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Center(
        child: Icon(
          Icons.play_circle_fill_rounded,
          color: Colors.white,
          size: 38,
        ),
      ),
    );
  }

  // ── 5. YOUR COURSES SECTION ────────────────────────────────────────────────
  Widget _buildYourCoursesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Your Courses',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
              ),
            ),
            GestureDetector(
              onTap: () {},
              child: Row(
                children: [
                  Text(
                    'View All',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF4F46E5),
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: Color(0xFF4F46E5),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (_isLoading)
          const Center(child: CircularProgressIndicator())
        else if (_enrolledCourses.isEmpty)
          const Center(child: Text('No courses enrolled yet.'))
        else
          ..._enrolledCourses.map((course) => _buildCourseCard(course)),
      ],
    );
  }

  Widget _buildCourseCard(CourseModel course) {
    final String title = course.title;
    final String teacher = course.instructor;
    final int completedCount =
        LearningProgressService.instance.completedLessonCountForCourse(course.id);
    final int totalLessons = course.lessonsCount > 0 ? course.lessonsCount : 1;
    final double progress = (completedCount / totalLessons).clamp(0.0, 1.0);
    final String progressText =
        completedCount > 0 ? '${(progress * 100).round()}% Completed' : 'Start Learning';
    final String lessonsText = '$completedCount / ${course.lessonsCount} Lessons';
    final Color accentColor = const Color(0xFF10B981);
    final Color bgColor = context.isDarkMode ? context.surfaceSubtleBg : const Color(0xFFECFDF5);
    final IconData iconData = Icons.school_rounded;
    final bool hasNetThumb = course.thumbnailUrl.startsWith('http://') ||
        course.thumbnailUrl.startsWith('https://');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.borderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: context.isDarkMode ? const Color(0x28000000) : const Color(0x08000000),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Left Thumbnail
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 76,
              height: 76,
              color: bgColor,
              child: hasNetThumb
                  ? Image.network(
                      course.thumbnailUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Icon(
                        iconData,
                        color: accentColor,
                        size: 38,
                      ),
                    )
                  : Icon(
                      iconData,
                      color: accentColor,
                      size: 38,
                    ),
            ),
          ),
          const SizedBox(width: 14),

          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: context.textPrimary,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => _showCourseOptionsMenu(context, course),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(4.0),
                        child: Icon(
                          Icons.more_vert_rounded,
                          size: 18,
                          color: context.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),

                // Teacher
                Row(
                  children: [
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: context.surfaceSubtleBg,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.person_rounded,
                        size: 11,
                        color: context.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      teacher,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // Progress text
                Text(
                  progressText,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                  ),
                ),
                const SizedBox(height: 3),

                // Progress Bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: bgColor,
                    valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                  ),
                ),
                const SizedBox(height: 8),

                // Lessons count & Action Button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      lessonsText,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: context.textSecondary,
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CoursePlaylistScreen(course: course),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        height: 32,
                        width: 98,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: accentColor.withValues(alpha: 0.25), width: 1),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              'Continue',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: accentColor,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 13,
                              color: accentColor,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── 6. MOTIVATION CARD ────────────────────────────────────────────────────
  Widget _buildMotivationCard() {
    final isDark = context.isDarkMode;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? context.cardBg : const Color(0xFFF5F3FF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? context.borderColor : const Color(0xFFEDE9FE), width: 1),
      ),
      child: Row(
        children: [
          // Trophy Badge
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF3B2D00) : Colors.amber.shade100,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Text(
                '🏆',
                style: TextStyle(fontSize: 22),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Motivational message
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Keep Learning, Keep Growing! 🌱',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  "You're doing great! Complete more lessons and earn your certificate.",
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: context.textSecondary,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // 75% Circular Indicator
          SizedBox(
            width: 50,
            height: 50,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 50,
                  height: 50,
                  child: CircularProgressIndicator(
                    value: 0.75,
                    strokeWidth: 5,
                    backgroundColor: isDark ? context.surfaceSubtleBg : const Color(0xFFDDD6FE),
                    valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF6366F1)),
                  ),
                ),
                Text(
                  '75%',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF4F46E5),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── 7. RECENTLY WATCHED SECTION ───────────────────────────────────────────
  Widget _buildRecentlyWatchedSection() {
    if (_recentlyWatched.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recently Watched',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
              ),
            ),
            GestureDetector(
              onTap: () {},
              child: Row(
                children: [
                  Text(
                    'View All',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF4F46E5),
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: Color(0xFF4F46E5),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        ..._recentlyWatched.map((item) => _buildRecentlyWatchedCard(item)),
      ],
    );
  }

  Widget _buildRecentlyWatchedCard(Map<String, dynamic> item) {
    final String title = item['title'];
    final String course = item['course'];
    final String duration = item['duration'];
    final Color color = item['color'];
    final bool isBookmarked = _bookmarkedLessons.contains(title);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.borderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: context.isDarkMode ? const Color(0x28000000) : const Color(0x06000000),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Video Thumbnail
          Container(
            width: 88,
            height: 56,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  Icons.play_circle_fill_rounded,
                  color: color,
                  size: 28,
                ),
                Positioned(
                  right: 4,
                  bottom: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      duration,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  course,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: context.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          // Bookmark & Options Actions
          IconButton(
            icon: Icon(
              isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              color: isBookmarked ? const Color(0xFF4F46E5) : context.textSecondary,
              size: 20,
            ),
            onPressed: () {
              setState(() {
                if (isBookmarked) {
                  _bookmarkedLessons.remove(title);
                } else {
                  _bookmarkedLessons.add(title);
                }
              });
            },
          ),
          InkWell(
            onTap: () => _showRecentlyWatchedOptionsMenu(context, item),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(4.0),
              child: Icon(
                Icons.more_vert_rounded,
                size: 18,
                color: context.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }

  // ── 8. EMPTY STATES FOR OTHER TABS ─────────────────────────────────────────
  Widget _buildSavedVideosTab() {
    return _buildEmptyState(
      icon: Icons.bookmark_border_rounded,
      title: 'No saved videos yet',
      subtitle: 'Save important lessons while learning to quickly watch them offline later.',
      buttonText: 'Explore Lessons',
    );
  }

  Widget _buildNotesTab() {
    return _buildEmptyState(
      icon: Icons.description_outlined,
      title: 'No notes yet',
      subtitle: 'Take notes during your robotics & IoT video lessons to review key concepts anytime.',
      buttonText: 'Start Taking Notes',
    );
  }

  Widget _buildCompletedTab() {
    return _buildEmptyState(
      icon: Icons.workspace_premium_outlined,
      title: 'No completed courses yet',
      subtitle: 'Finish all 24 lessons in your active course to earn your Edukkit Certificate!',
      buttonText: 'Continue Learning',
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    required String buttonText,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: context.surfaceSubtleBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: const Color(0xFF4F46E5),
                size: 34,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: context.textSecondary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _selectedTabIndex = 0; // Return to Enrolled tab
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4F46E5),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: Text(
                buttonText,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── 9. OVERFLOW POPUP MENUS ───────────────────────────────────────────────
  void _showCourseOptionsMenu(BuildContext context, CourseModel course) {
    final String title = course.title;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: context.surfaceBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.borderColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title Header
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Course Options',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: context.textSecondary,
                ),
              ),
              const SizedBox(height: 14),

              // Option 1: Course Details
              _buildMenuItem(
                icon: Icons.info_outline_rounded,
                label: 'Course Details',
                color: context.textPrimary,
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Opening details for $title'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
              ),

              // Option 2: Save for Later
              _buildMenuItem(
                icon: Icons.bookmark_outline_rounded,
                label: 'Save for Later',
                color: context.textPrimary,
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Saved $title for later'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
              ),

              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Divider(color: context.borderColor, height: 1),
              ),

              // Option 3: Remove from My Learning (Destructive)
              _buildMenuItem(
                icon: Icons.delete_outline_rounded,
                label: 'Remove from My Learning',
                color: const Color(0xFFEF4444),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Removed $title from My Learning'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  void _showRecentlyWatchedOptionsMenu(BuildContext context, Map<String, dynamic> item) {
    final String title = item['title'] ?? 'Video';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: context.surfaceBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.borderColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title Header
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Lesson Options',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: context.textSecondary,
                ),
              ),
              const SizedBox(height: 14),

              // Option 1: Continue Watching
              _buildMenuItem(
                icon: Icons.play_circle_outline_rounded,
                label: 'Continue Watching',
                color: context.textPrimary,
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Resuming $title'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
              ),

              // Option 2: Save Video
              _buildMenuItem(
                icon: Icons.bookmark_outline_rounded,
                label: 'Save Video',
                color: context.textPrimary,
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Saved $title'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
              ),

              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Divider(color: context.borderColor, height: 1),
              ),

              // Option 3: Remove from History (Destructive)
              _buildMenuItem(
                icon: Icons.delete_outline_rounded,
                label: 'Remove from History',
                color: const Color(0xFFEF4444),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Removed $title from history'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: color,
            ),
            const SizedBox(width: 14),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
