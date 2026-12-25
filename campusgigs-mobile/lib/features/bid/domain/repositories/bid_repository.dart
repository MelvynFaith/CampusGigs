import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/bid_entity.dart';

abstract interface class BidRepository {
  Future<Either<Failure, BidEntity>> submitBid(SubmitBidParams params);

  Future<Either<Failure, BidEntity>> updateBid(
    String bidId,
    SubmitBidParams params,
  );
}

final class SubmitBidParams {
  final String taskId;
  final double amount;
  final int estimatedDays;
  final String proposal;

  const SubmitBidParams({
    required this.taskId,
    required this.amount,
    required this.estimatedDays,
    required this.proposal,
  });

  Map<String, dynamic> toJson() {
    return {
      'taskId': taskId,
      'amount': amount,
      'estimatedDays': estimatedDays,
      'proposal': proposal,
    };
  }
}
