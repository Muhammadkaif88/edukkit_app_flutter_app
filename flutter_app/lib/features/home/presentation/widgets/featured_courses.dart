import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/core.dart';
import '../../../../models/course_model.dart' as app_course;
import '../../../../services/api_service.dart';
import '../../../../screens/courses/featured_courses_screen.dart';
import '../../../../screens/courses/course_detail_screen.dart';

/// Data Model for Featured Courses on Home Screen
class FeaturedCourseItem {
  final String id;
  final String title;
  final String subtitle;
  final String image;
  final double rating;
  final int totalLessons;
  final int displayOrder;
  final bool isActive;
  final app_course.CourseModel? rawCourse;

  const FeaturedCourseItem({
    required this.id,
    required this.title,
    this.subtitle = '',
    required this.image,
    required this.rating,
    required this.totalLessons,
    this.displayOrder = 0,
    this.isActive = true,
    this.rawCourse,
  });

  factory FeaturedCourseItem.fromAppCourse(app_course.CourseModel c) {
    return FeaturedCourseItem(
      id: c.id,
      title: c.title,
      subtitle: c.shortDescription.isNotEmpty ? c.shortDescription : c.description,
      image: c.thumbnailUrl.isNotEmpty ? c.thumbnailUrl : (c.assetPath ?? AppAssets.courseJuniorAutomation),
      rating: c.rating,
      totalLessons: c.lessonsCount,
      displayOrder: c.isFeatured ? 0 : 1,
      isActive: true,
      rawCourse: c,
    );
  }
}

/// FeaturedCourses Component for Edukkit Home Screen
/// Premium education-style horizontal carousel displaying live masterclass courses from FastAPI.
class FeaturedCourses extends StatefulWidget {
  final List<FeaturedCourseItem>? courses;
  final void Function(FeaturedCourseItem course)? onCourseTap;
  final VoidCallback? onSeeAllTap;

  const FeaturedCourses({
    super.key,
    this.courses,
    this.onCourseTap,
    this.onSeeAllTap,
  });

  @override
  State<FeaturedCourses> createState() => _FeaturedCoursesState();
}

class _FeaturedCoursesState extends State<FeaturedCourses> {
  List<FeaturedCourseItem> _liveCourses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    if (widget.courses != null && widget.courses!.isNotEmpty) {
      _liveCourses = widget.courses!;
      _isLoading = false;
    } else {
      _loadCoursesFromApi();
    }
  }

  Future<void> _loadCoursesFromApi() async {
    try {
      final courses = await ApiService().getCourses();
      if (mounted) {
        setState(() {
          _liveCourses = courses.map((c) => FeaturedCourseItem.fromAppCourse(c)).toList();
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _handleCourseTap(BuildContext context, FeaturedCourseItem item) {
    if (widget.onCourseTap != null) {
      widget.onCourseTap!(item);
      return;
    }

    final targetCourse = item.rawCourse ??
        app_course.CourseModel(
          id: item.id,
          title: item.title,
          description: item.subtitle,
          price: 0,
          thumbnailUrl: item.image,
          category: 'Electronics',
          isFreePreview: true,
        );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CourseDetailScreen(course: targetCourse),
      ),
    );
  }

  void _handleSeeAllTap(BuildContext context) {
    if (widget.onSeeAllTap != null) {
      widget.onSeeAllTap!();
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const FeaturedCoursesScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.2),
          ),
        ),
      );
    }

    final activeCourses = _liveCourses
        .where((c) => c.isActive)
        .toList()
      ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));

    if (activeCourses.isEmpty) {
      return const SizedBox.shrink();
    }

    const cardSpacing = 14.0;
    const cardWidth = 260.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. SECTION HEADER (Title, Subtitle & View All Action)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenMarginHorizontal),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Featured Masterclasses ⚡',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Industry-ready certification programs',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: context.textSecondary,
                    ),
                  ),
                ],
              ),
              InkWell(
                onTap: () => _handleSeeAllTap(context),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'View All',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF4F46E5),
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 11,
                        color: Color(0xFF4F46E5),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 2. HORIZONTAL LISTVIEW
        SizedBox(
          height: 250,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenMarginHorizontal),
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: activeCourses.length,
            separatorBuilder: (context, index) => const SizedBox(width: cardSpacing),
            itemBuilder: (context, index) {
              final course = activeCourses[index];
              return SizedBox(
                width: cardWidth,
                child: _buildCourseCard(context, course),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCourseCard(BuildContext context, FeaturedCourseItem course) {
    final isDark = context.isDarkMode;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _handleCourseTap(context, course),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            color: context.cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: context.borderColor,
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.25)
                    : const Color(0x0C0F172A),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Thumbnail + Badges
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(17)),
                    child: SizedBox(
                      height: 130,
                      width: double.infinity,
                      child: course.image.startsWith('http')
                          ? CachedNetworkImage(
                              imageUrl: course.image,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(color: const Color(0xFFEEF2FF)),
                              errorWidget: (context, url, error) => _buildFallbackThumbnail(),
                            )
                          : Image.asset(
                              course.image,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => _buildFallbackThumbnail(),
                            ),
                    ),
                  ),
                  // Rating Badge
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star_rounded, color: Color(0xFFFBBF24), size: 13),
                          const SizedBox(width: 3),
                          Text(
                            course.rating.toStringAsFixed(1),
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // FREE Badge
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF16A34A),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'FREE',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              // 2. Course Details
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: context.textPrimary,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.play_circle_outline_rounded,
                          size: 13,
                          color: Color(0xFF4F46E5),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${course.totalLessons} Lessons',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: context.textSecondary,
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
      ),
    );
  }

  Widget _buildFallbackThumbnail() {
    return Container(
      color: const Color(0xFFEEF2FF),
      child: const Center(
        child: Icon(Icons.school_rounded, color: Color(0xFF4F46E5), size: 36),
      ),
    );
  }
}
