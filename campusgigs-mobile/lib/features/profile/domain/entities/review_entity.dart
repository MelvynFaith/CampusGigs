import 'package:equatable/equatable.dart';

class ReviewEntity extends Equatable {
  final String id;
  final String contractId;
  final String reviewerUserId;
  final String reviewerUsername;
  final String? reviewerProfilePictureUrl;
  final double reviewerReputationScore;
  final String reviewedUserId;
  final int rating;
  final String comment;
  final DateTime createdAt;

  const ReviewEntity({
    required this.id,
    required this.contractId,
    required this.reviewerUserId,
    required this.reviewerUsername,
    required this.reviewerProfilePictureUrl,
    required this.reviewerReputationScore,
    required this.reviewedUserId,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  @override
  List<Object> get props => [
        id,
        contractId,
        reviewerUserId,
        reviewerUsername,
        reviewerProfilePictureUrl ?? '',
        reviewerReputationScore,
        reviewedUserId,
        rating,
        comment,
        createdAt,
      ];
}
