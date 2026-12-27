import 'lesson_model.dart';

class CourseModel {
  final String id;
  final String title;
  final String description;
  final String shortDescription;
  final String instructor;
  final double price;
  final String priceText;
  final String thumbnailUrl;
  final String? assetPath;
  final String category;
  final String level;
  final double rating;
  final int lessonsCount;
  final bool isFreePreview;
  final bool isKitIncluded;
  final bool isNew;
  final bool isPopular;
  final bool isRecommended;
  final bool isFeatured;
  final String? badgeText;
  final int? badgeColorHex;
  final bool isBookmarked;
  final List<LessonModel>? lessons;

  CourseModel({
    required this.id,
    required this.title,
    required this.description,
    this.shortDescription = '',
    this.instructor = 'Edukkit Team',
    required this.price,
    this.priceText = '',
    required this.thumbnailUrl,
    this.assetPath,
    required this.category,
    this.level = 'Beginner',
    this.rating = 4.8,
    this.lessonsCount = 9,
    this.isFreePreview = false,
    this.isKitIncluded = false,
    this.isNew = false,
    this.isPopular = false,
    this.isRecommended = false,
    this.isFeatured = false,
    this.badgeText,
    this.badgeColorHex,
    this.isBookmarked = false,
    this.lessons,
  });

  CourseModel copyWith({
    String? id,
    String? title,
    String? description,
    String? shortDescription,
    String? instructor,
    double? price,
    String? priceText,
    String? thumbnailUrl,
    String? assetPath,
    String? category,
    String? level,
    double? rating,
    int? lessonsCount,
    bool? isFreePreview,
    bool? isKitIncluded,
    bool? isNew,
    bool? isPopular,
    bool? isRecommended,
    bool? isFeatured,
    String? badgeText,
    int? badgeColorHex,
    bool? isBookmarked,
    List<LessonModel>? lessons,
  }) {
    return CourseModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      shortDescription: shortDescription ?? this.shortDescription,
      instructor: instructor ?? this.instructor,
      price: price ?? this.price,
      priceText: priceText ?? this.priceText,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      assetPath: assetPath ?? this.assetPath,
      category: category ?? this.category,
      level: level ?? this.level,
      rating: rating ?? this.rating,
      lessonsCount: lessonsCount ?? this.lessonsCount,
      isFreePreview: isFreePreview ?? this.isFreePreview,
      isKitIncluded: isKitIncluded ?? this.isKitIncluded,
      isNew: isNew ?? this.isNew,
      isPopular: isPopular ?? this.isPopular,
      isRecommended: isRecommended ?? this.isRecommended,
      isFeatured: isFeatured ?? this.isFeatured,
      badgeText: badgeText ?? this.badgeText,
      badgeColorHex: badgeColorHex ?? this.badgeColorHex,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      lessons: lessons ?? this.lessons,
    );
  }

  factory CourseModel.fromJson(Map<String, dynamic> json) {
    List<LessonModel>? parsedLessons;
    if (json['lessons'] != null && json['lessons'] is List) {
      parsedLessons = (json['lessons'] as List)
          .map((l) => LessonModel.fromJson(l as Map<String, dynamic>))
          .toList();
    }

    final rawThumb = (json['thumbnail'] ?? json['thumbnail_url'] ?? '').toString().trim();
    final safeThumb = rawThumb.startsWith('s3://') ? '' : rawThumb;
    final priceVal = (json['price'] as num?)?.toDouble() ?? 0.0;
    final isFreeVal = json['is_free'] == true ||
        json['is_free_preview'] == true ||
        priceVal <= 0.0;

    return CourseModel(
      id: json['id']?.toString() ?? '',
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      shortDescription: (json['short_description'] ?? json['description'] ?? '').toString(),
      instructor: (json['instructor'] ?? 'Edukkit Team').toString(),
      price: priceVal,
      priceText: json['price_text']?.toString() ??
          (isFreeVal ? 'FREE' : '₹${priceVal.toInt()}'),
      thumbnailUrl: safeThumb,
      assetPath: json['asset_path']?.toString(),
      category: (json['category'] ?? 'General').toString(),
      level: (json['level'] ?? 'Beginner').toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? 4.8,
      lessonsCount: (json['lessons_count'] as num?)?.toInt() ??
          (parsedLessons != null ? parsedLessons.length : 0),
      isFreePreview: isFreeVal,
      isKitIncluded: json['is_kit_included'] ?? false,
      isNew: json['is_new'] ?? false,
      isPopular: json['is_popular'] ?? false,
      isRecommended: json['is_recommended'] ?? false,
      isFeatured: json['is_featured'] ?? false,
      badgeText: json['badge_text'],
      badgeColorHex: json['badge_color_hex'],
      isBookmarked: json['is_bookmarked'] ?? false,
      lessons: parsedLessons,
    );
  }
}
