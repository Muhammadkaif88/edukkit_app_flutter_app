class ReviewModel {
  final int id;
  final int courseId;
  final String studentName;
  final String? studentAvatar;
  final double rating;
  final String reviewText;
  final String? createdAt;

  const ReviewModel({
    required this.id,
    required this.courseId,
    required this.studentName,
    this.studentAvatar,
    this.rating = 5.0,
    required this.reviewText,
    this.createdAt,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    return ReviewModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      courseId: (json['course_id'] as num?)?.toInt() ?? 0,
      studentName: json['student_name'] ?? 'Student',
      studentAvatar: json['student_avatar'],
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      reviewText: json['review_text'] ?? '',
      createdAt: json['created_at'],
    );
  }
}
