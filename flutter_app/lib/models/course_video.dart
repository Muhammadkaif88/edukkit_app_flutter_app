import 'package:flutter/foundation.dart';

/// Supported video streaming and hosting providers for Edukkit.
/// Architecture is provider-independent to easily switch or combine providers.
enum VideoProviderType {
  bunny,
  vimeo,
  vdocipher,
  mux,
  direct,
}

extension VideoProviderTypeExtension on VideoProviderType {
  String get displayName {
    switch (this) {
      case VideoProviderType.bunny:
        return 'Bunny Stream';
      case VideoProviderType.vimeo:
        return 'Vimeo';
      case VideoProviderType.vdocipher:
        return 'VdoCipher';
      case VideoProviderType.mux:
        return 'Mux';
      case VideoProviderType.direct:
        return 'Direct Stream';
    }
  }

  static VideoProviderType fromString(String? value) {
    if (value == null) return VideoProviderType.direct;
    final lower = value.trim().toLowerCase();
    switch (lower) {
      case 'bunny':
      case 'bunnystream':
        return VideoProviderType.bunny;
      case 'vimeo':
        return VideoProviderType.vimeo;
      case 'vdocipher':
      case 'vdo_cipher':
        return VideoProviderType.vdocipher;
      case 'mux':
        return VideoProviderType.mux;
      default:
        return VideoProviderType.direct;
    }
  }
}

/// Provider-independent video metadata representation.
@immutable
class CourseVideo {
  final String id;
  final String? courseId;
  final String? lessonId;
  final String title;
  final VideoProviderType provider;
  final String providerVideoId;
  final String? libraryId;
  final String? cdnHostname;
  final String? directUrl;
  final String? thumbnailUrl;
  final String? duration;
  final bool isPreview;
  final Map<String, dynamic>? metadata;

  const CourseVideo({
    required this.id,
    this.courseId,
    this.lessonId,
    required this.title,
    this.provider = VideoProviderType.bunny,
    required this.providerVideoId,
    this.libraryId,
    this.cdnHostname,
    this.directUrl,
    this.thumbnailUrl,
    this.duration,
    this.isPreview = false,
    this.metadata,
  });

  bool get isBunny => provider == VideoProviderType.bunny;
  bool get isDirect => provider == VideoProviderType.direct;

  CourseVideo copyWith({
    String? id,
    String? courseId,
    String? lessonId,
    String? title,
    VideoProviderType? provider,
    String? providerVideoId,
    String? libraryId,
    String? cdnHostname,
    String? directUrl,
    String? thumbnailUrl,
    String? duration,
    bool? isPreview,
    Map<String, dynamic>? metadata,
  }) {
    return CourseVideo(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      lessonId: lessonId ?? this.lessonId,
      title: title ?? this.title,
      provider: provider ?? this.provider,
      providerVideoId: providerVideoId ?? this.providerVideoId,
      libraryId: libraryId ?? this.libraryId,
      cdnHostname: cdnHostname ?? this.cdnHostname,
      directUrl: directUrl ?? this.directUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      duration: duration ?? this.duration,
      isPreview: isPreview ?? this.isPreview,
      metadata: metadata ?? this.metadata,
    );
  }

  factory CourseVideo.fromJson(Map<String, dynamic> json) {
    return CourseVideo(
      id: json['id'] as String? ?? '',
      courseId: json['course_id'] as String? ?? json['courseId'] as String?,
      lessonId: json['lesson_id'] as String? ?? json['lessonId'] as String?,
      title: json['title'] as String? ?? '',
      provider: VideoProviderTypeExtension.fromString(json['provider'] as String?),
      providerVideoId: json['provider_video_id'] as String? ?? json['providerVideoId'] as String? ?? '',
      libraryId: json['library_id'] as String? ?? json['libraryId'] as String?,
      cdnHostname: json['cdn_hostname'] as String? ?? json['cdnHostname'] as String?,
      directUrl: json['direct_url'] as String? ?? json['directUrl'] as String?,
      thumbnailUrl: json['thumbnail_url'] as String? ?? json['thumbnail'] as String?,
      duration: json['duration'] as String?,
      isPreview: json['is_preview'] as bool? ?? json['isPreview'] as bool? ?? false,
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'course_id': courseId,
      'lesson_id': lessonId,
      'title': title,
      'provider': provider.name,
      'provider_video_id': providerVideoId,
      'library_id': libraryId,
      'cdn_hostname': cdnHostname,
      'direct_url': directUrl,
      'thumbnail_url': thumbnailUrl,
      'duration': duration,
      'is_preview': isPreview,
      if (metadata != null) 'metadata': metadata,
    };
  }

  @override
  String toString() => 'CourseVideo(id: $id, provider: ${provider.name}, providerVideoId: $providerVideoId)';
}
