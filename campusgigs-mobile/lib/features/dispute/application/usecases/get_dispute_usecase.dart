import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/dispute_entity.dart';
import '../../domain/repositories/dispute_repository.dart';

final class GetDisputeUseCase {
  final DisputeRepository repository;

  const GetDisputeUseCase(this.repository);

  Future<Either<Failure, DisputeEntity>> call(String disputeId) {
    return repository.getDispute(disputeId);
  }
}
