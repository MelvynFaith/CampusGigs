import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/dispute_entity.dart';
import '../../domain/repositories/dispute_repository.dart';

final class DeliberateDisputeUseCase {
  final DisputeRepository repository;

  const DeliberateDisputeUseCase(this.repository);

  Future<Either<Failure, DisputeEntity>> call(String disputeId) {
    return repository.deliberate(disputeId);
  }
}
