import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/profile_entity.dart';
import '../entities/report_entity.dart';
import '../entities/review_entity.dart';

abstract interface class ProfileRepository {
  Future<Either<Failure, DashboardEntity>> getDashboard(String currentUserId);
  Future<Either<Failure, ProfileEntity>> getProfile(String userId);
  Future<Either<Failure, ReviewEntity>> submitReview(
    SubmitReviewParams params,
  );
  Future<Either<Failure, ReportEntity>> submitReport(
    String reportedUserId,
    String category,
    String? description,
  );
}

final class SubmitReviewParams {
  final String contractId;
  final int rating;
  final String comment;

  const SubmitReviewParams({
    required this.contractId,
    required this.rating,
    required this.comment,
  });

  Map<String, dynamic> toJson() => {
        'rating': rating,
        if (comment.trim().isNotEmpty) 'comment': comment.trim(),
      };
}
