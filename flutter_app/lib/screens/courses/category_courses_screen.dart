import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/course_model.dart';
import '../../services/api_service.dart';
import '../../shared/widgets/edukkit_bottom_navigation_bar.dart';
import '../main_navigation_screen.dart';
import 'course_detail_screen.dart';
import 'widgets/compact_category_course_banner.dart';

/// Reusable Category Courses Page with Compact Banner Style.
/// Displays a compact header, search entry point, category-filtered courses list
/// with full-bleed compact promotional banners, and the global floating bottom navigation.
class CategoryCoursesScreen extends StatefulWidget {
  final String categoryTitle;
  final String? subtitle;
  final List<CourseModel>? initialCourses;

  const CategoryCoursesScreen({
    super.key,
    required this.categoryTitle,
    this.subtitle,
    this.initialCourses,
  });

  @override
  State<CategoryCoursesScreen> createState() => _CategoryCoursesScreenState();
}

class _CategoryCoursesScreenState extends State<CategoryCoursesScreen> {
  final int _currentNavIndex = 2; // Courses tab is active
  final ApiService _apiService = ApiService();
  late List<CourseModel> _courses;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialCourses != null && widget.initialCourses!.isNotEmpty) {
      _courses = widget.initialCourses!;
    } else {
      _courses = [];
      _loadCategoryCourses();
    }
  }

  Future<void> _loadCategoryCourses() async {
    setState(() => _isLoading = true);
    try {
      final allCourses = await _apiService.getCourses();
      if (allCourses.isNotEmpty && mounted) {
        final filtered = allCourses.where((c) {
          final target = widget.categoryTitle.toLowerCase().trim();
          final cat = c.category.toLowerCase().trim();
          if (target.contains('robot') && cat.contains('robot')) return true;
          if (target.contains('electr') && cat.contains('electr')) return true;
          if (target.contains('ai') && cat.contains('ai')) return true;
          if ((target.contains('3d') || target.contains('print')) && (cat.contains('3d') || cat.contains('print'))) return true;
          if (target.contains('iot') && cat.contains('iot')) return true;
          return cat.contains(target) || target.contains(cat);
        }).toList();

        if (filtered.isNotEmpty) {
          setState(() {
            _courses = filtered;
            _isLoading = false;
          });
          return;
        }
      }
    } catch (e) {
      debugPrint('[CategoryCoursesScreen] API load error: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  String get _computedSubtitle {
    if (widget.subtitle != null && widget.subtitle!.isNotEmpty) {
      return widget.subtitle!;
    }
    final title = widget.categoryTitle.toLowerCase();
    if (title.contains('robot')) {
      return 'Build, experiment & master robotics';
    } else if (title.contains('electr')) {
      return 'Master circuits, components & PCB design';
    } else if (title.contains('ai')) {
      return 'Explore artificial intelligence & prompt engineering';
    } else if (title.contains('3d') || title.contains('print')) {
      return 'Create physical prototypes & 3D models';
    } else {
      return 'Build smart IoT devices & cloud connections';
    }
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
      backgroundColor: const Color(0xFFF8FAFC), // Light, clean Edukkit background
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            // ── Scrollable Page Content ──────────────────────────────────
            Positioned.fill(
              child: RefreshIndicator(
                onRefresh: _loadCategoryCourses,
                color: const Color(0xFF5B50EC),
                child: ListView(
                  padding: const EdgeInsets.only(
                    left: 18,
                    right: 18,
                    top: 12,
                    bottom: 100, // Bottom padding for floating navigation bar
                  ),
                  children: [
                    // 1. Compact Top Bar (Back Arrow + Title + Search Icon)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Material(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                onTap: () => Navigator.of(context).pop(),
                                borderRadius: BorderRadius.circular(12),
                                child: const Padding(
                                  padding: EdgeInsets.all(6.0),
                                  child: Icon(
                                    Icons.arrow_back_rounded,
                                    color: Color(0xFF0F172A),
                                    size: 22,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              widget.categoryTitle,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                          ],
                        ),
                        // Search Action Button
                        Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x0F000000),
                                blurRadius: 10,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: IconButton(
                            icon: const Icon(
                              Icons.search_rounded,
                              color: Color(0xFF0F172A),
                              size: 20,
                            ),
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Search tapped'),
                                  duration: Duration(seconds: 1),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // 2. Compact Subtitle (Context description)
                    Text(
                      _computedSubtitle,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF64748B),
                      ),
                    ),

                    const SizedBox(height: 16),

                    if (_isLoading && _courses.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF5B50EC)),
                          ),
                        ),
                      )
                    else if (_courses.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Text(
                            'No courses found in this category.',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      )
                    else
                      // 3. Compact Course Banners List
                      ..._courses.map((course) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: CompactCategoryCourseBanner(
                            course: course,
                            onTap: () => _openCourseDetail(course),
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),

            // ── Floating Bottom Navigation Bar ───────────────────────────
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
