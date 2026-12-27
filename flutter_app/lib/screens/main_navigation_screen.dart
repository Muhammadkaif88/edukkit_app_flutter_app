import 'package:flutter/material.dart';
import '../features/home/presentation/screens/home_screen.dart';
import 'learning/my_learning_screen.dart';
import 'courses/tech_courses_tab.dart';
import 'school/school_screen.dart';
import 'store/store_screen.dart';
import '../shared/widgets/widgets.dart';

/// Root Navigation Shell for Edukkit
///
/// Features 5 main tabs:
/// 1. Home
/// 2. My Learning
/// 3. Courses
/// 4. School
/// 5. Store (Wrapped with FeatureGuard — displays Coming Soon overlay if unavailable)
class MainNavigationScreen extends StatefulWidget {
  final int initialIndex;

  const MainNavigationScreen({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  late int _currentIndex;
  int _previousIndex = 0;

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      const HomeScreen(),
      const MyLearningScreen(),
      const TechCoursesTab(),
      const SchoolScreen(),
      FeatureGuard(
        featureKey: 'store',
        fallbackTitle: 'DIY Hardware Store',
        fallbackMessage:
            'Our robotics & DIY hardware store is launching soon! Explore our free masterclasses in the meantime.',
        onExploreFreeCourses: () {
          setState(() {
            _currentIndex = 2; // Switch to Courses Tab
          });
        },
        child: StoreScreen(onExitStore: _onExitStore),
      ),
    ];
    final safeInitial = widget.initialIndex.clamp(0, 4);
    _currentIndex = safeInitial;
    _previousIndex = (safeInitial == 4) ? 0 : safeInitial;
  }

  void _onTabTapped(int index) {
    if (index == _currentIndex) return;
    setState(() {
      if (_currentIndex != 4) {
        _previousIndex = _currentIndex;
      }
      _currentIndex = index;
    });
  }

  void _onExitStore() {
    setState(() {
      _currentIndex = _previousIndex;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_currentIndex != 0) {
          setState(() {
            _currentIndex = 0;
          });
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        extendBody: true,
        drawer: const AppDrawer(),
        body: IndexedStack(
          index: _currentIndex,
          children: _pages,
        ),
        bottomNavigationBar: _currentIndex == 4
            ? null
            : EdukkitBottomNavigationBar(
                currentIndex: _currentIndex,
                onTap: _onTabTapped,
              ),
      ),
    );
  }
}
