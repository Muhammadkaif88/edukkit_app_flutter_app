import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../models/course_model.dart';
import '../../providers/settings_provider.dart';
import '../../services/api_service.dart';
import 'category_courses_screen.dart';
import 'featured_courses_screen.dart';
import 'popular_courses_screen.dart';
import 'new_recommended_courses_screen.dart';
import 'all_categories_screen.dart';
import 'robotics_courses_screen.dart';
import 'electronics_courses_screen.dart';
import 'iot_courses_screen.dart';
import 'diy_kits_courses_screen.dart';
import 'three_d_printing_courses_screen.dart';
import 'course_detail_screen.dart';
import '../home/search_screen.dart';
import 'data/course_categories_config.dart';
import 'widgets/category_chip.dart';
import 'widgets/explore_category_tile.dart';
import 'widgets/featured_course_banner.dart';
import 'widgets/new_recommended_card.dart';
import 'widgets/popular_course_card.dart';

class CoursesHomeScreen extends StatefulWidget {
  const CoursesHomeScreen({super.key});

  @override
  State<CoursesHomeScreen> createState() => _CoursesHomeScreenState();
}

class _CoursesHomeScreenState extends State<CoursesHomeScreen> {
  final ApiService _apiService = ApiService();
  String _selectedCategory = 'All';

  CourseModel? _featuredCourse;
  List<CourseModel> _popularCourses = [];
  List<CourseModel> _newAndRecommendedCourses = [];
  List<CourseModel> _allApiCourses = [];
  final Set<String> _bookmarkedCourseIds = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCoursesFromApi();
  }

  Future<void> _loadCoursesFromApi() async {
    setState(() => _isLoading = true);
    try {
      final courses = await _apiService.getCourses();
      if (mounted) {
        if (courses.isEmpty) {
          setState(() {
            _allApiCourses = [];
            _featuredCourse = null;
            _popularCourses = [];
            _newAndRecommendedCourses = [];
            _isLoading = false;
          });
          return;
        }

        final feat = courses.firstWhere(
          (c) => c.isFeatured,
          orElse: () => courses.first,
        );

        final popular = courses
            .where((c) =>
                c.id != feat.id &&
                (c.isPopular || c.rating >= 4.8))
            .take(4)
            .toList();
        final resolvedPopular = popular.isNotEmpty
            ? popular
            : courses.where((c) => c.id != feat.id).take(4).toList();

        final recommended = courses
            .where((c) =>
                c.id != feat.id &&
                !resolvedPopular.any((p) => p.id == c.id))
            .take(4)
            .toList();
        final resolvedRecommended = recommended.isNotEmpty
            ? recommended
            : courses.where((c) => c.id != feat.id).skip(2).take(4).toList();

        setState(() {
          _allApiCourses = courses;
          _featuredCourse = feat;
          _popularCourses = resolvedPopular;
          _newAndRecommendedCourses = resolvedRecommended;
          _isLoading = false;
        });
        return;
      }
    } catch (e) {
      debugPrint('[CoursesHomeScreen] API fetch failed: $e');
    }
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  void _onCategorySelected(String category) {
    if (category == 'All') {
      setState(() {
        _selectedCategory = 'All';
      });
      return;
    }

    final initial = _allApiCourses.isNotEmpty
        ? _allApiCourses.where((c) {
            final target = category.toLowerCase().trim();
            final cat = c.category.toLowerCase().trim();
            if (target.contains('robot') && cat.contains('robot')) return true;
            if (target.contains('electr') && cat.contains('electr')) return true;
            if (target.contains('ai') && cat.contains('ai')) return true;
            if ((target.contains('3d') || target.contains('print')) && (cat.contains('3d') || cat.contains('print'))) return true;
            if (target.contains('iot') && cat.contains('iot')) return true;
            return cat.contains(target) || target.contains(cat);
          }).toList()
        : null;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CategoryCoursesScreen(
          categoryTitle: category,
          initialCourses: initial,
        ),
      ),
    );
  }

  void _onViewAllTapped(String sectionName) {
    if (sectionName == 'Featured Course' || sectionName == 'Featured Courses') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const FeaturedCoursesScreen(),
        ),
      );
      return;
    }
    if (sectionName == 'Popular Courses' || sectionName == 'Popular Course') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const PopularCoursesScreen(),
        ),
      );
      return;
    }
    if (sectionName == 'New & Recommended') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const NewRecommendedCoursesScreen(),
        ),
      );
      return;
    }
    final cat = (_selectedCategory == 'All') ? 'Robotics' : _selectedCategory;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CategoryCoursesScreen(
          categoryTitle: cat,
        ),
      ),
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

  void _openSearch() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SearchScreen()),
    );
  }

  List<CourseModel> _filterList(List<CourseModel> list) {
    if (_selectedCategory == 'All') return list;
    return list.where((c) {
      if (_selectedCategory.startsWith('IoT')) return c.category.toLowerCase().contains('iot');
      if (_selectedCategory == '3D Printing') return c.category.toLowerCase().contains('3d');
      return c.category.toLowerCase().contains(_selectedCategory.toLowerCase());
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    SettingsProvider? settingsProvider;
    try {
      settingsProvider = Provider.of<SettingsProvider>(context, listen: true);
    } catch (_) {
      settingsProvider = null;
    }

    final filteredPopular = _filterList(_popularCourses);
    final filteredNew = _filterList(_newAndRecommendedCourses);

    final featuredCourseWithState = _featuredCourse?.copyWith(
      isBookmarked: _bookmarkedCourseIds.contains(_featuredCourse!.id),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _loadCoursesFromApi,
          color: const Color(0xFF4F46E5),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),

                  // ── 1. Top Bar ──────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              settingsProvider?.tr('courses') ?? 'Courses',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF0F172A),
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              settingsProvider?.tr('tagline') ?? 'Learn. Build. Innovate. 🚀',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),

                        // Circular Search Icon Button (Right side)
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: _openSearch,
                            borderRadius: BorderRadius.circular(24),
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                  width: 1,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x08000000),
                                    blurRadius: 10,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.search_rounded,
                                size: 22,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── 2. Category Filter Chips (Horizontal Scroll) ────────
                  if (_isLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                      child: LinearProgressIndicator(
                        backgroundColor: Color(0xFFE2E8F0),
                        valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF4F46E5)),
                        minHeight: 2,
                      ),
                    ),

                  CategoryFilterChipsBar(
                    categories: CourseCategoriesConfig.filterCategories,
                    selectedCategory: _selectedCategory,
                    onCategorySelected: _onCategorySelected,
                  ),

                  const SizedBox(height: 20),

                  // ── 3. Featured Course (Large Banner Card) ──────────────
                  _buildSectionHeader(
                    title: settingsProvider?.tr('featuredCourse') ?? 'Featured Course',
                    viewAllText: settingsProvider?.tr('viewAll') ?? 'View All',
                    onViewAll: () => _onViewAllTapped('Featured Course'),
                  ),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: featuredCourseWithState != null
                        ? FeaturedCourseBanner(
                            course: featuredCourseWithState,
                            onStartCourse: () => _openCourseDetail(featuredCourseWithState),
                            onToggleBookmark: () => _toggleBookmark(featuredCourseWithState),
                          )
                        : _buildEmptyState(
                            _isLoading
                                ? 'Loading courses...'
                                : 'No featured courses published yet.',
                          ),
                  ),

                  const SizedBox(height: 28),

                  // ── 4. Popular Courses (Horizontal Scroll Cards) ────────
                  _buildSectionHeader(
                    title: settingsProvider?.tr('popularCourses') ?? 'Popular Courses',
                    viewAllText: settingsProvider?.tr('viewAll') ?? 'View All',
                    onViewAll: () => _onViewAllTapped('Popular Courses'),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 305,
                    child: filteredPopular.isEmpty
                        ? _buildEmptyState('No popular courses in this category.')
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            scrollDirection: Axis.horizontal,
                            itemCount: filteredPopular.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 14),
                            itemBuilder: (context, index) {
                              final course = filteredPopular[index].copyWith(
                                isBookmarked:
                                    _bookmarkedCourseIds.contains(filteredPopular[index].id),
                              );
                              return PopularCourseCard(
                                course: course,
                                onTap: () => _openCourseDetail(course),
                                onToggleBookmark: () => _toggleBookmark(course),
                              );
                            },
                          ),
                  ),

                  const SizedBox(height: 28),

                  // ── 5. Explore by Category (Grid List / Cards) ──────────
                  _buildSectionHeader(
                    title: settingsProvider?.tr('exploreByCategory') ?? 'Explore by Category',
                    viewAllText: settingsProvider?.tr('viewAll') ?? 'View All',
                    onViewAll: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AllCategoriesScreen(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 156,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: CourseCategoriesConfig.exploreCategories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final item = CourseCategoriesConfig.exploreCategories[index];
                        return ExploreCategoryTile(
                          categoryItem: item,
                          onTap: () {
                            Widget targetScreen;
                            switch (item.id) {
                              case 'robotics':
                                targetScreen = const RoboticsCoursesScreen();
                                break;
                              case 'electronics':
                                targetScreen = const ElectronicsCoursesScreen();
                                break;
                              case 'iot':
                                targetScreen = const IotCoursesScreen();
                                break;
                              case 'diy_kits':
                                targetScreen = const DiyKitsCoursesScreen();
                                break;
                              case '3d_printing':
                              case '3d-printing':
                                targetScreen = const ThreeDPrintingCoursesScreen();
                                break;
                              default:
                                targetScreen = CategoryCoursesScreen(
                                  categoryTitle: item.title,
                                );
                                break;
                            }
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => targetScreen),
                            );
                          },
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ── 6. New & Recommended (Horizontal Scroll Cards) ──────
                  _buildSectionHeader(
                    title: settingsProvider?.tr('newRecommended') ?? 'New & Recommended',
                    viewAllText: settingsProvider?.tr('viewAll') ?? 'View All',
                    onViewAll: () => _onViewAllTapped('New & Recommended'),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 285,
                    child: filteredNew.isEmpty
                        ? _buildEmptyState('No courses available.')
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            scrollDirection: Axis.horizontal,
                            itemCount: filteredNew.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 14),
                            itemBuilder: (context, index) {
                              final course = filteredNew[index].copyWith(
                                isBookmarked:
                                    _bookmarkedCourseIds.contains(filteredNew[index].id),
                              );
                              return NewRecommendedCard(
                                course: course,
                                onTap: () => _openCourseDetail(course),
                                onToggleBookmark: () => _toggleBookmark(course),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    String viewAllText = 'View All',
    VoidCallback? onViewAll,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF0F172A),
              letterSpacing: -0.3,
            ),
          ),
          InkWell(
            onTap: onViewAll,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Row(
                children: [
                  Text(
                    viewAllText,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF4F46E5),
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: Color(0xFF4F46E5),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String text) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF1F5F9)),
        ),
        child: Text(
          text,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }
}
