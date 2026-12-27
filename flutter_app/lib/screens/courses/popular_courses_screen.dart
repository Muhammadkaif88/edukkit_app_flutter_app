import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/course_model.dart';
import '../../services/api_service.dart';
import '../../shared/widgets/edukkit_bottom_navigation_bar.dart';
import '../main_navigation_screen.dart';
import 'course_detail_screen.dart';
import 'widgets/popular_course_card.dart';

/// Dedicated Popular Courses View All Screen for Edukkit.
/// Displays top-rated courses in a full vertical list using the Edukkit design system.
class PopularCoursesScreen extends StatefulWidget {
  final List<CourseModel>? initialCourses;

  const PopularCoursesScreen({super.key, this.initialCourses});

  @override
  State<PopularCoursesScreen> createState() => _PopularCoursesScreenState();
}

class _PopularCoursesScreenState extends State<PopularCoursesScreen> {
  final int _currentNavIndex = 2; // Courses tab is active
  final ApiService _apiService = ApiService();
  final Set<String> _bookmarkedCourseIds = {};
  late List<CourseModel> _popularCourses;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialCourses != null && widget.initialCourses!.isNotEmpty) {
      _popularCourses = widget.initialCourses!;
    } else {
      _popularCourses = [];
      _loadPopularCourses();
    }
  }

  Future<void> _loadPopularCourses() async {
    setState(() => _isLoading = true);
    try {
      final courses = await _apiService.getCourses();
      if (courses.isNotEmpty && mounted) {
        final popular = courses
            .where((c) =>
                c.isPopular ||
                c.level.toLowerCase() == 'beginner' ||
                c.rating >= 4.8)
            .toList();
        setState(() {
          _popularCourses = popular.isNotEmpty ? popular : courses;
          _isLoading = false;
        });
        return;
      }
    } catch (e) {
      debugPrint('[PopularCoursesScreen] API load error: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  void _onNavTap(int index) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => MainNavigationScreen(initialIndex: index),
      ),
      (route) => false,
    );
  }

  void _toggleBookmark(CourseModel course) {
    final isBookmarked = _bookmarkedCourseIds.contains(course.id);
    setState(() {
      if (isBookmarked) {
        _bookmarkedCourseIds.remove(course.id);
      } else {
        _bookmarkedCourseIds.add(course.id);
      }
    });

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isBookmarked ? Icons.bookmark_remove_rounded : Icons.bookmark_added_rounded,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Text(
              isBookmarked
                  ? 'Removed "${course.title}" from saved courses'
                  : 'Saved "${course.title}" to bookmarks!',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF4F46E5),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  void _openCourseDetail(CourseModel course) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CourseDetailScreen(course: course),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            // ── 1. Scrollable Main Page Content ──────────────────────────
            Positioned.fill(
              child: RefreshIndicator(
                onRefresh: _loadPopularCourses,
                color: const Color(0xFF4F46E5),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.only(
                    left: 18,
                    right: 18,
                    top: 12,
                    bottom: 110, // Bottom padding for global floating navigation bar
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── TOP BAR (Back Arrow + Subtitle Header) ───────────
                      Row(
                        children: [
                          // Compact Back Arrow Button
                          Material(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              onTap: () => Navigator.of(context).pop(),
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.arrow_back_rounded,
                                  color: Color(0xFF0F172A),
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),

                          // Header Title & Subtitle
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Popular Courses',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF0F172A),
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Most enrolled & top rated by students',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      if (_isLoading && _popularCourses.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(40),
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF4F46E5)),
                            ),
                          ),
                        )
                      else
                        // ── POPULAR COURSES VERTICAL CARDS ─────────────────
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _popularCourses.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 16),
                          itemBuilder: (context, index) {
                            final course = _popularCourses[index].copyWith(
                              isBookmarked: _bookmarkedCourseIds
                                  .contains(_popularCourses[index].id),
                            );

                            return PopularCourseCard(
                              course: course,
                              onTap: () => _openCourseDetail(course),
                              onToggleBookmark: () => _toggleBookmark(course),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),

            // ── 2. Floating Global Bottom Navigation Bar ─────────────────
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: EdukkitBottomNavigationBar(
                currentIndex: _currentNavIndex,
                onTap: _onNavTap,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
