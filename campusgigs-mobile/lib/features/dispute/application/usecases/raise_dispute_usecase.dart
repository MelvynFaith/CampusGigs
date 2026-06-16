import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/dispute_entity.dart';
import '../../domain/repositories/dispute_repository.dart';

final class RaiseDisputeUseCase {
  final DisputeRepository repository;

  const RaiseDisputeUseCase(this.repository);

  Future<Either<Failure, DisputeEntity>> call(RaiseDisputeParams params) {
    return repository.raiseDispute(params);
  }
}
