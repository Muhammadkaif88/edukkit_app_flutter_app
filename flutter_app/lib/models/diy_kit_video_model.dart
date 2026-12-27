class DiyKitVideoModel {
  final int id;
  final String title;
  final String description;
  final String? thumbnailUrl;
  final String? videoUrl;
  final String duration;
  final int displayOrder;
  final bool isFree;
  final bool isPublished;

  const DiyKitVideoModel({
    required this.id,
    required this.title,
    required this.description,
    this.thumbnailUrl,
    this.videoUrl,
    required this.duration,
    required this.displayOrder,
    required this.isFree,
    required this.isPublished,
  });

  static String? _extractThumbnail(String? thumb, String? videoUrl) {
    if (thumb != null && thumb.trim().isNotEmpty) return thumb.trim();
    if (videoUrl != null && videoUrl.trim().isNotEmpty) {
      final regExp = RegExp(
        r'(?:youtu\.be\/|youtube\.com\/(?:embed\/|v\/|watch\?v=|shorts\/|watch\?.+&v=))([\w-]{11})',
        caseSensitive: false,
      );
      final match = regExp.firstMatch(videoUrl);
      if (match != null && match.groupCount >= 1) {
        final videoId = match.group(1);
        return 'https://img.youtube.com/vi/$videoId/hqdefault.jpg';
      }
    }
    return null;
  }

  factory DiyKitVideoModel.fromJson(Map<String, dynamic> json) {
    final vUrl = json['video_url'] as String?;
    final rawThumb = json['thumbnail'] ?? json['thumbnail_url'];
    return DiyKitVideoModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      thumbnailUrl: _extractThumbnail(rawThumb?.toString(), vUrl),
      videoUrl: vUrl,
      duration: json['duration']?.toString() ?? '10:00',
      displayOrder: json['display_order'] is int
          ? json['display_order']
          : int.tryParse(json['display_order']?.toString() ?? '0') ?? 0,
      isFree: json['is_free'] ?? true,
      isPublished: json['is_published'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'thumbnail': thumbnailUrl,
      'video_url': videoUrl,
      'duration': duration,
      'display_order': displayOrder,
      'is_free': isFree,
      'is_published': isPublished,
    };
  }
}
