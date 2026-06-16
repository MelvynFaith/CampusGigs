import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/contract_entity.dart';
import '../../domain/repositories/contract_repository.dart';

class DeliverMilestoneParams {
  final String contractId;
  final String milestoneId;
  final String notes;
  final String attachmentUrl;

  const DeliverMilestoneParams({
    required this.contractId,
    required this.milestoneId,
    required this.notes,
    required this.attachmentUrl,
  });
}

final class DeliverMilestoneUseCase {
  final ContractRepository repository;
  const DeliverMilestoneUseCase(this.repository);

  Future<Either<Failure, ContractEntity>> call(DeliverMilestoneParams p) {
    return repository.deliverMilestone(
      contractId: p.contractId,
      milestoneId: p.milestoneId,
      notes: p.notes,
      attachmentUrl: p.attachmentUrl,
    );
  }
}
