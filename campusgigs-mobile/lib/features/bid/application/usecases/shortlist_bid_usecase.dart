import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/bid_entity.dart';
import '../../domain/repositories/bid_repository.dart';

final class ShortlistBidUseCase {
  final BidRepository repository;

  const ShortlistBidUseCase(this.repository);

  Future<Either<Failure, BidEntity>> call(String bidId) {
    return repository.shortlistBid(bidId);
  }
}
