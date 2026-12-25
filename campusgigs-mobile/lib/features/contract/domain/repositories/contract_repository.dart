import 'package:dartz/dartz.dart';

import '../../../../core/attachments/attachment_upload.dart';
import '../../../../core/error/failures.dart';
import '../entities/contract_entity.dart';

abstract interface class ContractRepository {
  Future<Either<Failure, ContractEntity>> getContract(String contractId);
  Future<Either<Failure, ContractEntity>> markDelivered(
    String contractId, {
    String? notes,
    List<AttachmentUpload> files,
  });
  Future<Either<Failure, ContractEntity>> acceptDelivery(String contractId);
  Future<Either<Failure, ContractEntity>> requestRevision(
    String contractId,
    String reason,
  );
  Future<Either<Failure, ContractEntity>> acceptMilestone({
    required String contractId,
    required String milestoneId,
  });
  Future<Either<Failure, ContractEntity>> deliverMilestone({
    required String contractId,
    required String milestoneId,
    required String notes,
    required String attachmentUrl,
  });
}
