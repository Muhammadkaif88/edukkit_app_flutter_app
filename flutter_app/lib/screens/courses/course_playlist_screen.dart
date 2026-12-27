import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/core.dart';
import '../../models/course_model.dart';
import '../../models/lesson_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../auth/login_screen.dart';
import '../store/store_checkout_screen.dart';
import 'lesson_player_screen.dart';

/// Redesigned Course Lesson / Playlist Screen.
/// Recreates the exact UI reference design with a full-bleed hero banner,
/// tab navigation, vertical lesson playlist with free preview vs locked badges,
/// duration tags, action icons, three-dot menus, and bottom enrollment CTA.
class CoursePlaylistScreen extends StatefulWidget {
  final CourseModel course;
  final List<LessonModel>? lessons;

  const CoursePlaylistScreen({
    super.key,
    required this.course,
    this.lessons,
  });

  @override
  State<CoursePlaylistScreen> createState() => _CoursePlaylistScreenState();
}

class _CoursePlaylistScreenState extends State<CoursePlaylistScreen> {
  int _selectedTabIndex = 0; // 0: Lessons, 1: Resources
  List<LessonModel> _lessonsList = [];
  bool _isLoadingLessons = false;
  bool _isOwned = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.lessons ?? widget.course.lessons;
    if (initial != null && initial.isNotEmpty) {
      _lessonsList = initial;
    }
    _fetchCourseLessons();
  }

  Future<void> _fetchCourseLessons() async {
    if (_lessonsList.isEmpty) {
      setState(() => _isLoadingLessons = true);
    }
    try {
      final results = await Future.wait([
        ApiService().getCourseDetail(widget.course.id),
        ApiService().getCourseAccess(widget.course.id),
      ]);
      final detailed = results[0] as CourseModel?;
      final access = results[1] as Map<String, dynamic>;
      final owned = access['is_owned'] == true ||
          access['is_free'] == true ||
          widget.course.isFreePreview ||
          widget.course.price <= 0;

      if (mounted) {
        final rawLessons = detailed?.lessons ?? _lessonsList;
        setState(() {
          _isOwned = owned;
          _lessonsList = rawLessons
              .map((l) => owned ? l.copyWith(isLocked: false) : l)
              .toList();
          _isLoadingLessons = false;
        });
      }
    } catch (e) {
      debugPrint('[CoursePlaylistScreen] Failed to fetch lessons: $e');
      if (mounted) {
        setState(() => _isLoadingLessons = false);
      }
    }
  }

  void _onShareCourse() {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.share_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Course link copied for "${widget.course.title}"',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF4F46E5),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _onLessonTap(LessonModel lesson) {
    final isLocked = !_isOwned && !AppConfig.freeOnlyMode && lesson.isLocked && !lesson.isFreePreview;
    if (isLocked) {
      _showLockedDialog(lesson);
    } else {
      _playLesson(lesson);
    }
  }

  void _playLesson(LessonModel lesson) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LessonPlayerScreen(
          courseTitle: widget.course.title,
          initialLessonTitle: lesson.title,
          lessons: _lessonsList,
          course: widget.course,
        ),
      ),
    );
  }

  void _showLockedDialog(LessonModel lesson) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        decoration: BoxDecoration(
          color: context.surfaceBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.isDarkMode ? const Color(0xFF475569) : const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: context.surfaceSubtleBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_rounded,
                color: Color(0xFF4F46E5),
                size: 30,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Lesson ${lesson.number} is Locked',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Enroll in "${widget.course.title}" to unlock all ${widget.course.lessonsCount > 0 ? widget.course.lessonsCount : _lessonsList.length} lessons, full projects, hardware kits and resources.',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                height: 1.45,
                color: context.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _showEnrollDialog();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4F46E5),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  widget.course.price > 0
                      ? 'Buy Course (₹${widget.course.price.toInt()}) to Unlock'
                      : 'Enroll Now to Unlock',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEnrollDialog() async {
    if (AppConfig.freeOnlyMode || widget.course.price <= 0) {
      return;
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!auth.isAuthenticated) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      if (!mounted || !Provider.of<AuthProvider>(context, listen: false).isAuthenticated) {
        return;
      }
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoreCheckoutScreen(courseToBuy: widget.course),
      ),
    );
    if (mounted) {
      _fetchCourseLessons();
    }
  }

  void _showLessonMenu(BuildContext context, LessonModel lesson) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        decoration: BoxDecoration(
          color: context.surfaceBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: context.isDarkMode ? const Color(0xFF475569) : const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              lesson.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${lesson.type} • ${lesson.duration}',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: context.textSecondary,
              ),
            ),
            const Divider(height: 24),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.play_circle_outline_rounded, color: Color(0xFF4F46E5)),
              title: Text(
                'Play Lesson',
                style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w600, color: context.textPrimary),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _onLessonTap(lesson);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.download_for_offline_outlined, color: Color(0xFF4F46E5)),
              title: Text(
                'Download for Offline',
                style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w600, color: context.textPrimary),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _showToast('Downloading "${lesson.title}" for offline playback...');
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.bookmark_border_rounded, color: Color(0xFF4F46E5)),
              title: Text(
                'Bookmark Lesson',
                style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w600, color: context.textPrimary),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _showToast('Saved "${lesson.title}" to your saved lessons!');
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showToast(String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
        ),
        backgroundColor: const Color(0xFF1E293B),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: context.scaffoldBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: context.textPrimary,
            size: 18,
          ),
        ),
        title: Text(
          widget.course.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.plusJakartaSans(
            color: context.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _onShareCourse,
            icon: const Icon(
              Icons.share_outlined,
              color: Color(0xFF4F46E5),
              size: 22,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Course Hero Banner (Removed as per request)
              // _buildHeroBanner(context),

              // 2. Tab Section (Lessons | Resources)
              _buildTabSection(),

              const SizedBox(height: 16),

              // 3. Tab Content
              if (_selectedTabIndex == 0)
                _buildLessonsPlaylist(context)
              else
                _buildResourcesSection(context),
            ],
          ),
        ),
      ),
    );
  }


  // ── 2. Tab Section ────────────────────────────────────────────────────────
  Widget _buildTabSection() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildTabItem(
                index: 0,
                label: 'Lessons',
                icon: Icons.play_circle_fill_rounded,
              ),
            ),
            Expanded(
              child: _buildTabItem(
                index: 1,
                label: 'Resources',
                icon: Icons.description_outlined,
              ),
            ),
          ],
        ),
        const Divider(height: 1, color: Color(0xFFE2E8F0)),
      ],
    );
  }

  Widget _buildTabItem({
    required int index,
    required String label,
    required IconData icon,
  }) {
    final isSelected = _selectedTabIndex == index;
    final color = isSelected ? const Color(0xFF4F46E5) : const Color(0xFF64748B);

    return InkWell(
      onTap: () => setState(() => _selectedTabIndex = index),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 18),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          // Underline indicator for selected tab
          Container(
            height: 3,
            width: 84,
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF4F46E5) : Colors.transparent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }

  // ── 3. Lessons Playlist Content ──────────────────────────────────────────
  Widget _buildLessonsPlaylist(BuildContext context) {
    if (_isLoadingLessons) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_lessonsList.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: context.cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.borderColor),
          ),
          child: Text(
            'Lessons for this course will appear here once published.',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: context.textSecondary,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          // Vertical List of Lesson Cards
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _lessonsList.length,
            itemBuilder: (context, index) {
              return _buildLessonCard(context, _lessonsList[index]);
            },
          ),

          const SizedBox(height: 12),

          // Bottom Promotional Free Trial CTA Card
          _buildBottomFreeTrialCard(context),
        ],
      ),
    );
  }

  Widget _buildLessonCard(BuildContext context, LessonModel lesson) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isNarrow = screenWidth < 360;
    final thumbnailWidth = isNarrow ? 84.0 : 96.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => _onLessonTap(lesson),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.borderColor),
              boxShadow: [
                BoxShadow(
                  color: context.isDarkMode ? const Color(0x28000000) : const Color(0x0A0F172A),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // 1. Lesson Number
                SizedBox(
                  width: isNarrow ? 14 : 18,
                  child: Text(
                    '${lesson.number}',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF4F46E5),
                    ),
                  ),
                ),
                SizedBox(width: isNarrow ? 6 : 10),

                // 2. Video Thumbnail (16:9 aspect ratio)
                SizedBox(
                  width: thumbnailWidth,
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Base image
                          if (lesson.assetThumbnail != null && lesson.assetThumbnail!.isNotEmpty)
                            Image.asset(
                              lesson.assetThumbnail!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _buildFallbackThumbnail(),
                            )
                          else if (lesson.thumbnailUrl.isNotEmpty)
                            Image.network(
                              lesson.thumbnailUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _buildFallbackThumbnail(),
                            )
                          else
                            _buildFallbackThumbnail(),

                          // Dark overlay for locked items
                          if (lesson.isLocked)
                            Container(color: Colors.black.withValues(alpha: 0.4)),

                          // Center play / lock overlay icon
                          Center(
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: lesson.isLocked
                                    ? Colors.black.withValues(alpha: 0.5)
                                    : Colors.white.withValues(alpha: 0.9),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                lesson.isLocked ? Icons.lock_rounded : Icons.play_arrow_rounded,
                                color: lesson.isLocked ? Colors.white : const Color(0xFF0F172A),
                                size: 14,
                              ),
                            ),
                          ),

                          // Bottom-left badge (FREE PREVIEW / LOCKED)
                          Positioned(
                            left: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                color: lesson.isFreePreview
                                    ? const Color(0xFF4F46E5) // Indigo for Free Preview
                                    : const Color(0xFF1E293B), // Dark for Locked
                                borderRadius: const BorderRadius.only(
                                  topRight: Radius.circular(5),
                                  bottomLeft: Radius.circular(10),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (lesson.isLocked) ...[
                                    const Icon(Icons.lock_rounded, color: Colors.white, size: 7),
                                    const SizedBox(width: 2),
                                  ],
                                  Text(
                                    lesson.isFreePreview ? 'FREE PREVIEW' : 'LOCKED',
                                    style: GoogleFonts.plusJakartaSans(
                                      color: Colors.white,
                                      fontSize: 7.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // 3. Lesson Information (Title + Metadata)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        lesson.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: context.textPrimary,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.ondemand_video_rounded,
                            size: 12,
                            color: Color(0xFF4F46E5),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            lesson.type,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: context.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),

                // 4. Right side (Duration badge pill + 3-dots menu)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Duration Badge Pill
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: context.isDarkMode ? const Color(0xFF2E236C) : const Color(0xFFF0EBFF),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        lesson.duration,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF818CF8),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Three Dots Menu
                    InkWell(
                      onTap: () => _showLessonMenu(context, lesson),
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackThumbnail() {
    return Container(
      color: const Color(0xFFEEF2FF),
      child: const Center(
        child: Icon(
          Icons.play_circle_outline_rounded,
          color: Color(0xFF4F46E5),
          size: 20,
        ),
      ),
    );
  }

  // ── 4. Bottom Promotional Card ────────────────────────────────────────────
  Widget _buildBottomFreeTrialCard(BuildContext context) {
    final isDark = context.isDarkMode;
    // In free-only MVP mode, we show a simple 'All lessons are free' banner.
    if (AppConfig.freeOnlyMode) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF052E16) : const Color(0xFFF0FDF4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isDark ? const Color(0xFF166534) : const Color(0xFFBBF7D0)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF14532D) : const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.lock_open_rounded, color: Color(0xFF16A34A), size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'All lessons are free!',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5, fontWeight: FontWeight.w800, color: const Color(0xFF16A34A)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Watch every lesson at no cost during our free launch.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10.5, fontWeight: FontWeight.w500, color: context.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    // ── Original paid-mode promotional card ───────────────────────────────
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? context.cardBg : const Color(0xFFF4F0FF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? context.borderColor : const Color(0xFFE2D9FF)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isDark ? context.surfaceSubtleBg : const Color(0xFFEEF2FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.card_giftcard_rounded, color: Color(0xFF4F46E5), size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Watch the first 3 lessons for free.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5, fontWeight: FontWeight.w800, color: context.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  'Enroll now to unlock all lessons, projects and resources.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10.5, fontWeight: FontWeight.w500, color: context.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () => _showEnrollDialog(),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFF4F46E5), width: 1.2),
              backgroundColor: isDark ? context.surfaceBg : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            child: Text(
              'Enroll Now',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11.5, fontWeight: FontWeight.w800, color: const Color(0xFF818CF8)),
            ),
          ),
        ],
      ),
    );
  }

  // ── 5. Resources Tab Content ─────────────────────────────────────────────
  Widget _buildResourcesSection(BuildContext context) {
    final resourcesList = [
      {
        'title': '${widget.course.title} Student Lab Manual',
        'type': 'PDF Document',
        'size': '12.4 MB',
        'icon': Icons.picture_as_pdf_rounded,
      },
      {
        'title': 'Circuit Schematics & Component Diagrams',
        'type': 'PDF Schematics',
        'size': '4.8 MB',
        'icon': Icons.developer_board_rounded,
      },
      {
        'title': 'Complete Source Code & Project Repository',
        'type': 'ZIP Archive',
        'size': '8.2 MB',
        'icon': Icons.code_rounded,
      },
      {
        'title': '3D Printable Robot Parts (.STL & .STEP)',
        'type': '3D CAD Models',
        'size': '15.6 MB',
        'icon': Icons.view_in_ar_rounded,
      },
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Course Resources & Downloads',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Download project files, manuals, schematics and code samples.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              color: context.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: resourcesList.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (ctx, idx) {
              final res = resourcesList[idx];
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: context.borderColor),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: context.surfaceSubtleBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        res['icon'] as IconData,
                        color: const Color(0xFF4F46E5),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            res['title'] as String,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: context.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${res['type']} • ${res['size']}',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              color: context.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.download_for_offline_rounded,
                        color: Color(0xFF4F46E5),
                        size: 24,
                      ),
                      onPressed: () => _showToast('Downloading ${res['title']}...'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
