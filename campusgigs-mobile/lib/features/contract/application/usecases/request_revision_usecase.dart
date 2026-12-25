import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/contract_entity.dart';
import '../../domain/repositories/contract_repository.dart';

final class RequestRevisionUseCase {
  final ContractRepository repository;

  const RequestRevisionUseCase(this.repository);

  Future<Either<Failure, ContractEntity>> call(
    String contractId,
    String reason,
  ) {
    return repository.requestRevision(contractId, reason);
  }
}
