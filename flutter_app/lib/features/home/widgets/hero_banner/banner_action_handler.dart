import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../services/api_service.dart';
import '../../../../screens/courses/category_courses_screen.dart';
import '../../../../screens/courses/course_detail_screen.dart';
import '../../../../screens/courses/courses_home_screen.dart';
import '../../../../screens/store/store_diy_kit_detail_screen.dart';
import '../../../../screens/store/store_product_detail_screen.dart';
import '../../../../screens/store/store_screen.dart';
import '../../models/hero_banner_model.dart';

/// Reusable Production Navigation Handler for Edukkit Banners.
/// Dispatches click actions from Admin Panel configuration.
class BannerActionHandler {
  BannerActionHandler._();

  static Future<void> execute(
    BuildContext context, {
    required BannerClickAction action,
    String? targetValue,
  }) async {
    final String target = targetValue?.trim() ?? '';

    switch (action) {
      case BannerClickAction.openCourse:
        if (target.isNotEmpty) {
          final course = await ApiService().getCourseDetail(target);
          if (!context.mounted) return;
          if (course != null) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course)),
            );
            return;
          }
        }
        if (context.mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CoursesHomeScreen()),
          );
        }
        break;

      case BannerClickAction.openCategory:
        if (target.isNotEmpty && context.mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CategoryCoursesScreen(categoryTitle: target),
            ),
          );
        }
        break;

      case BannerClickAction.openProduct:
        if (target.isNotEmpty) {
          final product = await ApiService().getProductDetail(target);
          if (!context.mounted) return;
          if (product != null) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => product.isDIYKit
                    ? StoreDiyKitDetailScreen(kit: product)
                    : StoreProductDetailScreen(product: product),
              ),
            );
            return;
          }
        }
        if (context.mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const StoreScreen()),
          );
        }
        break;

      case BannerClickAction.openStore:
        if (context.mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const StoreScreen()),
          );
        }
        break;

      case BannerClickAction.openExternalUrl:
      case BannerClickAction.openYouTube:
      case BannerClickAction.openPdf:
      case BannerClickAction.openWebView:
        if (target.isNotEmpty) {
          final uri = Uri.tryParse(target);
          if (uri != null && await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          } else {
            debugPrint('Could not launch URL: $target');
          }
        }
        break;

      case BannerClickAction.openCustomScreen:
        if (target.toLowerCase().contains('store') && context.mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const StoreScreen()),
          );
        } else if (target.toLowerCase().contains('course') && context.mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CoursesHomeScreen()),
          );
        }
        break;

      case BannerClickAction.doNothing:
        debugPrint('Banner tapped with action: doNothing');
        break;
    }
  }
}
