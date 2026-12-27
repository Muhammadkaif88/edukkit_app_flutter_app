/// Model representing an app feature switchboard state from the backend.
class AppFeatureModel {
  final String key;
  final String title;
  final String status; // 'LIVE', 'COMING_SOON', 'HIDDEN'
  final String message;

  const AppFeatureModel({
    required this.key,
    required this.title,
    this.status = 'LIVE',
    this.message = 'This feature is launching soon. Stay tuned!',
  });

  bool get isLive => status.toUpperCase() == 'LIVE';
  bool get isComingSoon => status.toUpperCase() == 'COMING_SOON';
  bool get isHidden => status.toUpperCase() == 'HIDDEN';

  factory AppFeatureModel.fromJson(String key, Map<String, dynamic> json) {
    return AppFeatureModel(
      key: key,
      title: json['title'] ?? key,
      status: json['status'] ?? 'LIVE',
      message: json['message'] ?? 'This feature is launching soon. Stay tuned!',
    );
  }
}
