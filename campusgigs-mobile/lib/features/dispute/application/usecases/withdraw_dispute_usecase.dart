import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/dispute_entity.dart';
import '../../domain/repositories/dispute_repository.dart';

final class WithdrawDisputeUseCase {
  final DisputeRepository repository;

  const WithdrawDisputeUseCase(this.repository);

  Future<Either<Failure, DisputeEntity>> call(String disputeId) {
    return repository.withdrawDispute(disputeId);
  }
}
