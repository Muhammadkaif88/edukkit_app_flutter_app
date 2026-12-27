import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/features/home/models/hero_banner_model.dart';
import 'package:flutter_app/models/category_model.dart';
import 'package:flutter_app/models/course_model.dart';
import 'package:flutter_app/models/lesson_model.dart';
import 'package:flutter_app/screens/store/models/store_models.dart';
import 'package:flutter_app/services/learning_progress_service.dart';

void main() {
  group('Backend API Contract Model Parsing', () {
    test('HeroBannerModel parses /api/banners payload with order_index and target_type', () {
      final banner = HeroBannerModel.fromBackendJson({
        'id': 3,
        'title': 'couser',
        'subtitle': 'new one',
        'image_url': 'https://example.neon.tech/uploads/banners/test.png?X-Amz-Signature=abc',
        'redirect_url': 'https://edukkit.com',
        'target_type': 'external',
        'target_id': null,
        'order_index': 2,
        'is_active': true,
      });

      expect(banner.id, '3');
      expect(banner.title, 'couser');
      expect(banner.subtitle, 'new one');
      expect(banner.displayOrder, 2);
      expect(banner.clickAction, BannerClickAction.openExternalUrl);
      expect(banner.targetValue, 'https://edukkit.com');
      expect(banner.imagePath.startsWith('https://'), isTrue);
    });

    test('CategoryModel parses /api/categories payload with int id and name', () {
      final cat = CategoryModel.fromJson({
        'id': 5,
        'name': '3D Printing',
        'slug': '3d-printing',
        'description': null,
        'is_active': true,
      });

      expect(cat.id, '5');
      expect(cat.title, '3D Printing');
      expect(cat.slug, '3d-printing');
      expect(cat.icon, 'view_in_ar_rounded');
      expect(cat.isActive, isTrue);
    });

    test('CourseModel & LessonModel parse /api/courses/<id> payload safely', () {
      final course = CourseModel.fromJson({
        'id': 16,
        'title': 'test one',
        'description': '',
        'short_description': '',
        'thumbnail': 'https://example.neon.tech/thumb.jpg',
        'price': 0.0,
        'original_price': 1499.0,
        'category': 'AI',
        'level': 'Beginner',
        'instructor': 'Edukkit Lead Instructor',
        'is_free': true,
        'is_published': true,
        'lessons_count': 1,
        'lessons': [
          {
            'id': 121,
            'course_id': 16,
            'title': 'Lesson 1:',
            'description': '',
            'duration': 300,
            'order_index': 1,
            'is_free_preview': true,
            'notes_pdf': 'https://example.neon.tech/notes.pdf',
            'circuit_diagram': '',
          }
        ],
      });

      expect(course.id, '16');
      expect(course.isFreePreview, isTrue);
      expect(course.lessonsCount, 1);
      expect(course.lessons, isNotNull);
      expect(course.lessons!.length, 1);

      final LessonModel lesson = course.lessons!.first;
      expect(lesson.id, '121');
      expect(lesson.duration, '05:00');
      expect(lesson.isFreePreview, isTrue);
      expect(lesson.notesPdf, 'https://example.neon.tech/notes.pdf');
      expect(lesson.resources, contains('https://example.neon.tech/notes.pdf'));
    });

    test('CourseModel sanitizes raw s3:// thumbnail from /api/my-learning/', () {
      final course = CourseModel.fromJson({
        'id': 16,
        'title': 'test one',
        'thumbnail': 's3://uploads/courses/thumbnails/test.jpg',
        'price': 0.0,
        'is_free': true,
      });

      expect(course.thumbnailUrl, isEmpty);
    });

    test('StoreProduct & StoreOrder parse /api/products and /api/payments/cashfree/orders', () {
      final product = StoreProduct.fromBackendJson({
        'id': 4,
        'name': 'Smart Obstacle Avoiding Car Kit',
        'description': 'Build an autonomous car',
        'price': 1299.0,
        'original_price': 1699.0,
        'stock': 28,
        'images': ['assets/images/products/smart_robot_car_kit.png'],
        'category': 'DIY Kits',
        'type': 'diy_kit',
        'is_active': true,
      });

      expect(product.id, '4');
      expect(product.isDIYKit, isTrue);
      expect(product.price, 1299.0);
      expect(product.images, ['assets/images/products/smart_robot_car_kit.png']);

      final order = StoreOrder.fromBackendJson({
        'id': 'EDK-FREE-20261227-42D5',
        'items': [
          {
            'item_type': 'course',
            'item_id': 16,
            'name_snapshot': 'test one',
            'unit_price': 0.0,
            'quantity': 1,
          }
        ],
        'total_payable': 0.0,
        'payment_status': 'PAYMENT_SUCCESS',
        'order_status': 'PAID',
        'created_at': '2026-12-27T11:06:28.082899+00:00',
      });

      expect(order.id, 'EDK-FREE-20261227-42D5');
      expect(order.isPaid, isTrue);
      expect(order.items.length, 1);
      expect(order.items.first.product.name, 'test one');
    });

    test('WatchedLessonProgress only marks unfinished videos as Continue Learning', () {
      final partial = WatchedLessonProgress(
        courseId: '16',
        courseTitle: 'test one',
        lessonId: '121',
        lessonTitle: 'Lesson 1',
        positionSeconds: 90,
        durationSeconds: 300,
        updatedAt: DateTime.now(),
      );
      expect(partial.isInProgress, isTrue);
      expect(partial.progressPercent, 30);

      final completed = WatchedLessonProgress(
        courseId: '16',
        courseTitle: 'test one',
        lessonId: '121',
        lessonTitle: 'Lesson 1',
        positionSeconds: 295,
        durationSeconds: 300,
        isCompleted: true,
        updatedAt: DateTime.now(),
      );
      expect(completed.isInProgress, isFalse);
      expect(completed.progressPercent, 100);
    });
  });
}
