import 'package:flutter/material.dart';

class CategoryModel {
  final String id;
  final String title;
  final String slug;
  final String? description;
  final int courseCount;
  final String courseCountText;
  final String icon;
  final int order;
  final bool isActive;

  const CategoryModel({
    required this.id,
    required this.title,
    this.slug = '',
    this.description,
    this.courseCount = 0,
    this.courseCountText = '0 Courses',
    this.icon = 'developer_board_rounded',
    this.order = 0,
    this.isActive = true,
  });

  IconData get iconData {
    switch (icon) {
      case 'developer_board_rounded':
        return Icons.developer_board_rounded;
      case 'smart_toy_rounded':
        return Icons.smart_toy_rounded;
      case 'auto_awesome_rounded':
        return Icons.auto_awesome_rounded;
      case 'sensors_rounded':
        return Icons.sensors_rounded;
      case 'view_in_ar_rounded':
        return Icons.view_in_ar_rounded;
      case 'build_rounded':
        return Icons.build_rounded;
      default:
        return Icons.category_rounded;
    }
  }

  static String _inferIcon(String nameOrSlug) {
    final lower = nameOrSlug.toLowerCase();
    if (lower.contains('robot')) return 'smart_toy_rounded';
    if (lower.contains('electr')) return 'developer_board_rounded';
    if (lower.contains('ai') || lower.contains('artificial')) return 'auto_awesome_rounded';
    if (lower.contains('iot') || lower.contains('smart')) return 'sensors_rounded';
    if (lower.contains('3d') || lower.contains('print')) return 'view_in_ar_rounded';
    if (lower.contains('diy') || lower.contains('kit')) return 'build_rounded';
    return 'category_rounded';
  }

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    final name = (json['name'] ?? json['title'] ?? '').toString();
    final slug = (json['slug'] ?? name.toLowerCase().replaceAll(' ', '-')).toString();
    final count = (json['course_count'] as num?)?.toInt() ?? 0;
    final rawIcon = json['icon']?.toString();

    return CategoryModel(
      id: json['id']?.toString() ?? slug,
      title: name,
      slug: slug,
      description: json['description']?.toString(),
      courseCount: count,
      courseCountText: json['course_count_text']?.toString() ??
          (count == 1 ? '1 Course' : '$count Courses'),
      icon: (rawIcon != null && rawIcon.isNotEmpty) ? rawIcon : _inferIcon('$name $slug'),
      order: (json['order'] as num?)?.toInt() ??
          (json['order_index'] as num?)?.toInt() ??
          0,
      isActive: json['is_active'] ?? true,
    );
  }
}
