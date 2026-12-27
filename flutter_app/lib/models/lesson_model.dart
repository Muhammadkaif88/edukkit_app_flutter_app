import 'course_video.dart';

class LessonModel {
  final int number;
  final String? id;
  final String? courseId;
  final String title;
  final String thumbnailUrl;
  final String? assetThumbnail;
  final String duration;
  final String level;
  final String type;
  final bool isFreePreview;
  final bool isLocked;
  final bool isCompleted;
  final String videoUrl;
  final CourseVideo? video;
  final String? description;
  final List<String>? notes;
  final String? notesPdf;
  final String? circuitDiagramAsset;
  final List<String> resources;

  const LessonModel({
    required this.number,
    this.id,
    this.courseId,
    required this.title,
    this.thumbnailUrl = '',
    this.assetThumbnail,
    required this.duration,
    this.level = 'Beginner',
    this.type = 'Video Lesson',
    this.isFreePreview = false,
    this.isLocked = true,
    this.isCompleted = false,
    this.videoUrl = '',
    this.video,
    this.description,
    this.notes,
    this.notesPdf,
    this.circuitDiagramAsset,
    this.resources = const [],
  });

  LessonModel copyWith({
    int? number,
    String? id,
    String? courseId,
    String? title,
    String? thumbnailUrl,
    String? assetThumbnail,
    String? duration,
    String? level,
    String? type,
    bool? isFreePreview,
    bool? isLocked,
    bool? isCompleted,
    String? videoUrl,
    CourseVideo? video,
    String? description,
    List<String>? notes,
    String? notesPdf,
    String? circuitDiagramAsset,
    List<String>? resources,
  }) {
    return LessonModel(
      number: number ?? this.number,
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      title: title ?? this.title,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      assetThumbnail: assetThumbnail ?? this.assetThumbnail,
      duration: duration ?? this.duration,
      level: level ?? this.level,
      type: type ?? this.type,
      isFreePreview: isFreePreview ?? this.isFreePreview,
      isLocked: isLocked ?? this.isLocked,
      isCompleted: isCompleted ?? this.isCompleted,
      videoUrl: videoUrl ?? this.videoUrl,
      video: video ?? this.video,
      description: description ?? this.description,
      notes: notes ?? this.notes,
      notesPdf: notesPdf ?? this.notesPdf,
      circuitDiagramAsset: circuitDiagramAsset ?? this.circuitDiagramAsset,
      resources: resources ?? this.resources,
    );
  }

  static String _formatDuration(dynamic rawDuration) {
    if (rawDuration == null) return '05:00';
    if (rawDuration is num) {
      final totalSeconds = rawDuration.toInt();
      if (totalSeconds <= 0) return '05:00';
      final mins = totalSeconds ~/ 60;
      final secs = totalSeconds % 60;
      return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }
    final str = rawDuration.toString().trim();
    return str.isEmpty ? '05:00' : str;
  }

  factory LessonModel.fromJson(Map<String, dynamic> json) {
    final bool isPreview = json['is_free_preview'] ?? json['isFreePreview'] ?? false;
    final bool? rawLocked = json['is_locked'] ?? json['isLocked'];
    final String parsedDuration = _formatDuration(json['duration']);
    final String parsedVideoUrl =
        (json['video_url'] ?? json['videoUrl'] ?? '').toString();
    final String? parsedId = json['id']?.toString();
    final int parsedNumber =
        (json['number'] as num?)?.toInt() ??
        (json['order_index'] as num?)?.toInt() ??
        1;

    final rawNotesPdf = (json['notes_pdf'] ?? json['notesPdf'])?.toString().trim();
    final safeNotesPdf = (rawNotesPdf != null &&
            rawNotesPdf.isNotEmpty &&
            !rawNotesPdf.startsWith('s3://'))
        ? rawNotesPdf
        : null;

    final parsedResources = List<String>.from(json['resources'] ?? const []);
    if (safeNotesPdf != null && !parsedResources.contains(safeNotesPdf)) {
      parsedResources.add(safeNotesPdf);
    }

    final rawDiagram = (json['circuit_diagram_asset'] ??
            json['circuitDiagramAsset'] ??
            json['circuit_diagram'])
        ?.toString()
        .trim();
    final safeDiagram =
        (rawDiagram != null && rawDiagram.isNotEmpty && !rawDiagram.startsWith('s3://'))
            ? rawDiagram
            : null;

    return LessonModel(
      number: parsedNumber,
      id: parsedId,
      courseId: (json['courseId'] ?? json['course_id'])?.toString(),
      title: (json['title'] ?? '').toString(),
      thumbnailUrl: (json['thumbnail_url'] ?? json['thumbnail'] ?? '').toString(),
      assetThumbnail: (json['asset_thumbnail'] ?? json['assetThumbnail'])?.toString(),
      duration: parsedDuration,
      level: (json['level'] ?? 'Beginner').toString(),
      type: (json['type'] ?? 'Video Lesson').toString(),
      isFreePreview: isPreview,
      isLocked: rawLocked ?? !isPreview,
      isCompleted: json['is_completed'] ?? json['isCompleted'] ?? false,
      videoUrl: parsedVideoUrl,
      video: json['video'] != null
          ? CourseVideo.fromJson(json['video'] as Map<String, dynamic>)
          : parsedVideoUrl.isNotEmpty
              ? CourseVideo(
                  id: parsedId ?? 'vid_$parsedNumber',
                  title: (json['title'] ?? '').toString(),
                  provider: VideoProviderType.direct,
                  providerVideoId: '',
                  directUrl: parsedVideoUrl,
                  duration: parsedDuration,
                  isPreview: isPreview,
                )
              : null,
      description: json['description']?.toString(),
      notes: json['notes'] != null ? List<String>.from(json['notes']) : null,
      notesPdf: safeNotesPdf,
      circuitDiagramAsset: safeDiagram,
      resources: parsedResources,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'number': number,
      'id': id,
      'course_id': courseId,
      'title': title,
      'thumbnail_url': thumbnailUrl,
      'asset_thumbnail': assetThumbnail,
      'duration': duration,
      'level': level,
      'type': type,
      'is_free_preview': isFreePreview,
      'is_locked': isLocked,
      'is_completed': isCompleted,
      'video_url': videoUrl,
      if (video != null) 'video': video!.toJson(),
      'description': description,
      'notes': notes,
      'circuit_diagram_asset': circuitDiagramAsset,
      'resources': resources,
    };
  }
}

