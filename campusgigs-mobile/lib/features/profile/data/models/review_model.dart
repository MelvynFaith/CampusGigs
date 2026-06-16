import '../../domain/entities/review_entity.dart';

final class ReviewModel extends ReviewEntity {
  const ReviewModel({
    required super.id,
    required super.contractId,
    required super.reviewerUserId,
    required super.reviewerUsername,
    required super.reviewerProfilePictureUrl,
    required super.reviewerReputationScore,
    required super.reviewedUserId,
    required super.rating,
    required super.comment,
    required super.createdAt,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    return ReviewModel(
      id: (json['id'] ?? json['reviewId'] ?? '').toString(),
      contractId: (json['contractId'] ?? '').toString(),
      reviewerUserId: (json['reviewerUserId'] ?? '').toString(),
      reviewerUsername: (json['reviewerUsername'] ?? 'Reviewer').toString(),
      reviewerProfilePictureUrl: json['reviewerProfilePictureUrl']?.toString(),
      reviewerReputationScore: _doubleFrom(json['reviewerReputationScore'], 0),
      reviewedUserId: (json['reviewedUserId'] ?? '').toString(),
      rating: _intFrom(json['rating'], 0),
      comment: (json['comment'] ?? '').toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

double _doubleFrom(Object? value, double fallback) {
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

int _intFrom(Object? value, int fallback) {
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}
