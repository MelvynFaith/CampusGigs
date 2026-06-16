import 'package:equatable/equatable.dart';

import 'milestone_entity.dart';

enum ContractStatus {
  active,
  delivered,
  pendingReview,
  completed,
  disputed,
  autoDisputed,
  refunded,
  partiallySettled,
}

class ContractEntity extends Equatable {
  final String id;
  final String taskId;
  final String title;
  final String clientId;
  final String freelancerId;
  final double escrowTotal;
  final double escrowReleased;
  final ContractStatus status;
  final bool isMilestoneBased;
  final int remainingRevisions;
  final DateTime? createdAt;
  final List<MilestoneEntity> milestones;
  final String? deliveryNotes;
  final List<ContractAttachment> deliveryAttachments;

  const ContractEntity({
    required this.id,
    required this.taskId,
    required this.title,
    required this.clientId,
    required this.freelancerId,
    required this.escrowTotal,
    required this.escrowReleased,
    required this.status,
    required this.isMilestoneBased,
    required this.remainingRevisions,
    this.createdAt,
    required this.milestones,
    this.deliveryNotes,
    this.deliveryAttachments = const [],
  });

  @override
  List<Object> get props => [
        id,
        taskId,
        title,
        clientId,
        freelancerId,
        escrowTotal,
        escrowReleased,
        status,
        isMilestoneBased,
        remainingRevisions,
        createdAt ?? DateTime.fromMillisecondsSinceEpoch(0),
        milestones,
        deliveryNotes ?? '',
        deliveryAttachments,
      ];
}

/// A proof-of-work file attached to a contract delivery (stored as bytea on the
/// backend; [downloadUrl] is a relative API path).
class ContractAttachment extends Equatable {
  final String id;
  final String fileName;
  final String contentType;
  final int fileSize;
  final String downloadUrl;

  const ContractAttachment({
    required this.id,
    required this.fileName,
    required this.contentType,
    required this.fileSize,
    required this.downloadUrl,
  });

  @override
  List<Object?> get props => [id, fileName, contentType, fileSize, downloadUrl];
}
