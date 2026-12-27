import 'package:flutter/material.dart';

class CourseCategoryItem {
  final String id;
  final String title;
  final String courseCountText;
  final IconData icon;
  final String iconAsset;
  final Color iconColor;
  final Color backgroundColor;

  const CourseCategoryItem({
    required this.id,
    required this.title,
    required this.courseCountText,
    required this.icon,
    required this.iconAsset,
    required this.iconColor,
    required this.backgroundColor,
  });

  CourseCategoryItem copyWith({String? courseCountText}) {
    return CourseCategoryItem(
      id: id,
      title: title,
      courseCountText: courseCountText ?? this.courseCountText,
      icon: icon,
      iconAsset: iconAsset,
      iconColor: iconColor,
      backgroundColor: backgroundColor,
    );
  }
}

class CourseCategoriesConfig {
  CourseCategoriesConfig._();

  static const List<String> filterCategories = [
    'All',
    'Robotics',
    'Electronics',
    'AI',
    '3D Printing',
    'IoT & Smart Technology',
  ];

  static const List<CourseCategoryItem> exploreCategories = [
    CourseCategoryItem(
      id: 'robotics',
      title: 'Robotics',
      courseCountText: 'Explore',
      icon: Icons.smart_toy_rounded,
      iconAsset: 'assets/icons/category_robotics.png',
      iconColor: Color(0xFF7C3AED),
      backgroundColor: Color(0xFFF3E8FF),
    ),
    CourseCategoryItem(
      id: 'electronics',
      title: 'Electronics',
      courseCountText: 'Explore',
      icon: Icons.developer_board_rounded,
      iconAsset: 'assets/icons/category_electronics.png',
      iconColor: Color(0xFFEA580C),
      backgroundColor: Color(0xFFFFEDD5),
    ),
    CourseCategoryItem(
      id: 'ai',
      title: 'AI',
      courseCountText: 'Explore',
      icon: Icons.auto_awesome_rounded,
      iconAsset: 'assets/icons/category_ai.png',
      iconColor: Color(0xFF0284C7),
      backgroundColor: Color(0xFFE0F2FE),
    ),
    CourseCategoryItem(
      id: '3d_printing',
      title: '3D Printing',
      courseCountText: 'Explore',
      icon: Icons.view_in_ar_rounded,
      iconAsset: 'assets/icons/category_3d_printing.png',
      iconColor: Color(0xFFDB2777),
      backgroundColor: Color(0xFFFCE7F3),
    ),
    CourseCategoryItem(
      id: 'iot',
      title: 'IoT & Smart Technology',
      courseCountText: 'Explore',
      icon: Icons.sensors_rounded,
      iconAsset: 'assets/icons/category_iot.png',
      iconColor: Color(0xFF0D9488),
      backgroundColor: Color(0xFFCCFBF1),
    ),
    CourseCategoryItem(
      id: 'diy_kits',
      title: 'DIY Kits',
      courseCountText: 'Explore',
      icon: Icons.build_rounded,
      iconAsset: 'assets/icons/category_diy_kits.png',
      iconColor: Color(0xFF16A34A),
      backgroundColor: Color(0xFFDCFCE7),
    ),
  ];
}
