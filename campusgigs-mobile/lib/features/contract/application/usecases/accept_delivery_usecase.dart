import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/contract_entity.dart';
import '../../domain/repositories/contract_repository.dart';

final class AcceptDeliveryUseCase {
  final ContractRepository repository;

  const AcceptDeliveryUseCase(this.repository);

  Future<Either<Failure, ContractEntity>> call(String contractId) {
    return repository.acceptDelivery(contractId);
  }
}
