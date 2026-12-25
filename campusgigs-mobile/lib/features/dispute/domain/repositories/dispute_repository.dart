import 'package:dartz/dartz.dart';

import '../../../../core/attachments/attachment_upload.dart';
import '../../../../core/error/failures.dart';
import '../entities/dispute_context.dart';
import '../entities/dispute_entity.dart';

abstract interface class DisputeRepository {
  Future<Either<Failure, DisputeEntity>> getDispute(String disputeId);

  /// The newest dispute about a contract.
  Future<Either<Failure, DisputeEntity>> getDisputeForContract(
    String contractId,
  );
  Future<DisputeContext> getContext(DisputeEntity dispute);
  Future<Either<Failure, DisputeEntity>> raiseDispute(
      RaiseDisputeParams params);
  Future<Either<Failure, DisputeEntity>> submitEvidence(
    SubmitEvidenceParams params,
  );
  Future<Either<Failure, DisputeEntity>> withdrawDispute(String disputeId);
  Future<Either<Failure, DisputeEntity>> assign(String disputeId);
  Future<Either<Failure, DisputeEntity>> openEvidenceWindow(String disputeId);
  Future<Either<Failure, DisputeEntity>> deliberate(String disputeId);
  Future<Either<Failure, DisputeEntity>> resolve(ResolveDisputeParams params);
}

final class RaiseDisputeParams {
  final String contractId;
  final String reason;

  const RaiseDisputeParams({
    required this.contractId,
    required this.reason,
  });

  Map<String, dynamic> toJson() => {
        'contractId': contractId,
        'reason': reason,
      };
}

final class SubmitEvidenceParams {
  final String disputeId;
  final String description;
  final List<AttachmentUpload> files;

  const SubmitEvidenceParams({
    required this.disputeId,
    required this.description,
    this.files = const [],
  });
}

final class ResolveDisputeParams {
  final String disputeId;
  final DisputeResolution resolution;
  final double? partialAmount;
  final String? adminNotes;

  const ResolveDisputeParams({
    required this.disputeId,
    required this.resolution,
    this.partialAmount,
    this.adminNotes,
  });

  Map<String, dynamic> toJson() => {
        'resolution': resolution.apiStatus,
        if (partialAmount != null) 'freelancerAmount': partialAmount,
        if (adminNotes != null && adminNotes!.trim().isNotEmpty)
          'adminNotes': adminNotes!.trim(),
      };
}
