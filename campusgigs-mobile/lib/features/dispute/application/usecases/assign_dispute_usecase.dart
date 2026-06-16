import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/dispute_entity.dart';
import '../../domain/repositories/dispute_repository.dart';

final class AssignDisputeUseCase {
  final DisputeRepository repository;

  const AssignDisputeUseCase(this.repository);

  Future<Either<Failure, DisputeEntity>> call(String disputeId) {
    return repository.assign(disputeId);
  }
}
