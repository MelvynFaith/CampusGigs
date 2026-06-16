import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/bid_entity.dart';
import '../../domain/repositories/bid_repository.dart';

final class SubmitBidUseCase {
  final BidRepository repository;

  const SubmitBidUseCase(this.repository);

  Future<Either<Failure, BidEntity>> call(SubmitBidParams params) {
    return repository.submitBid(params);
  }
}
