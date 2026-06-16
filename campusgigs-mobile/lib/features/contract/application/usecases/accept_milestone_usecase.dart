import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/contract_entity.dart';
import '../../domain/repositories/contract_repository.dart';

final class AcceptMilestoneParams extends Equatable {
  final String contractId;
  final String milestoneId;

  const AcceptMilestoneParams({
    required this.contractId,
    required this.milestoneId,
  });

  @override
  List<Object> get props => [contractId, milestoneId];
}

final class AcceptMilestoneUseCase {
  final ContractRepository repository;

  const AcceptMilestoneUseCase(this.repository);

  Future<Either<Failure, ContractEntity>> call(AcceptMilestoneParams params) {
    return repository.acceptMilestone(
      contractId: params.contractId,
      milestoneId: params.milestoneId,
    );
  }
}
