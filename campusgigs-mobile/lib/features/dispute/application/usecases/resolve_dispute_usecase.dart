import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/dispute_entity.dart';
import '../../domain/repositories/dispute_repository.dart';

final class ResolveDisputeUseCase {
  final DisputeRepository repository;

  const ResolveDisputeUseCase(this.repository);

  Future<Either<Failure, DisputeEntity>> call(ResolveDisputeParams params) {
    return repository.resolve(params);
  }
}
