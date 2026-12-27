import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/course_model.dart';
import '../../models/featured_course_model.dart';
import '../../services/api_service.dart';
import '../../shared/widgets/edukkit_bottom_navigation_bar.dart';
import '../main_navigation_screen.dart';
import 'course_detail_screen.dart';
import 'widgets/featured_course_card.dart';

/// Featured Courses "View All" Screen for Edukkit.
/// Fetches live featured courses from Supabase.
class FeaturedCoursesScreen extends StatefulWidget {
  const FeaturedCoursesScreen({super.key});

  @override
  State<FeaturedCoursesScreen> createState() => _FeaturedCoursesScreenState();
}

class _FeaturedCoursesScreenState extends State<FeaturedCoursesScreen> {
  final int _currentNavIndex = 2; // Courses tab is active
  final ApiService _apiService = ApiService();
  List<CourseModel> _featuredCourses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFeaturedCourses();
  }

  Future<void> _loadFeaturedCourses() async {
    setState(() => _isLoading = true);
    try {
      final courses = await _apiService.getCourses();
      final featured = courses.where((c) => c.isFeatured).toList();
      if (mounted) {
        setState(() {
          _featuredCourses = featured.isNotEmpty ? featured : courses;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('[FeaturedCoursesScreen] API load error: $e');
      if (mounted) setState(() => _isLoading = false);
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

  FeaturedCourseModel _toFeaturedCardModel(CourseModel c) {
    return FeaturedCourseModel(
      id: c.id,
      title: c.title,
      category: c.category,
      description: c.shortDescription.isNotEmpty ? c.shortDescription : c.description,
      imageAsset: c.thumbnailUrl.isNotEmpty
          ? c.thumbnailUrl
          : (c.assetPath ?? 'assets/images/courses/featured_course_banner_artwork.png'),
      level: c.level,
      rating: c.rating,
      lessonCount: c.lessonsCount,
      kitIncluded: c.isKitIncluded,
      isFree: c.isFreePreview || c.price <= 0,
      price: c.price,
      isFeatured: c.isFeatured,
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
            Positioned.fill(
              child: RefreshIndicator(
                onRefresh: _loadFeaturedCourses,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.only(
                    left: 18,
                    right: 18,
                    top: 12,
                    bottom: 110,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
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
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFF1F5F9),
                                    width: 1.0,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x0A000000),
                                      blurRadius: 8,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.chevron_left_rounded,
                                  size: 26,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          GestureDetector(
                            onTap: () => Navigator.of(context).pop(),
                            child: Text(
                              'Back',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Featured Courses',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F172A),
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Top-rated interactive masterclasses',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (_isLoading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 48),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (_featuredCourses.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Text(
                            'No featured courses published yet.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _featuredCourses.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 14),
                          itemBuilder: (context, index) {
                            final course = _featuredCourses[index];
                            return FeaturedCourseCard(
                              course: _toFeaturedCardModel(course),
                              onTap: () => _openCourseDetail(course),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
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
