import 'package:equatable/equatable.dart';

import 'evidence_entity.dart';

const String systemAdminUuid = '00000000-0000-0000-0000-000000000000';

enum DisputeStatus {
  raised,
  underReview,
  evidenceCollection,
  deliberating,
  resolvedClient,
  resolvedFreelancer,
  resolvedPartial,
  withdrawn,
  autoDisputed,
}

enum DisputeResolution {
  client,
  freelancer,
  partial,
}

extension DisputeStatusLabel on DisputeStatus {
  String get apiName {
    return switch (this) {
      DisputeStatus.raised => 'RAISED',
      DisputeStatus.underReview => 'UNDER_REVIEW',
      DisputeStatus.evidenceCollection => 'EVIDENCE_COLLECTION',
      DisputeStatus.deliberating => 'DELIBERATING',
      DisputeStatus.resolvedClient => 'RESOLVED_CLIENT',
      DisputeStatus.resolvedFreelancer => 'RESOLVED_FREELANCER',
      DisputeStatus.resolvedPartial => 'RESOLVED_PARTIAL',
      DisputeStatus.withdrawn => 'WITHDRAWN',
      DisputeStatus.autoDisputed => 'AUTO_DISPUTED',
    };
  }
}

extension DisputeResolutionLabel on DisputeResolution {
  String get apiStatus {
    return switch (this) {
      DisputeResolution.client => 'RESOLVED_CLIENT',
      DisputeResolution.freelancer => 'RESOLVED_FREELANCER',
      DisputeResolution.partial => 'RESOLVED_PARTIAL',
    };
  }

  String get displayLabel {
    return switch (this) {
      DisputeResolution.client => 'CLIENT',
      DisputeResolution.freelancer => 'FREELANCER',
      DisputeResolution.partial => 'PARTIAL',
    };
  }
}

class DisputeEntity extends Equatable {
  final String id;
  final String contractId;
  final String raisedByUserId;
  final String reason;
  final DisputeStatus status;
  final bool isAutoDisputed;
  final List<EvidenceEntity> evidence;
  final String? adminNotes;
  final double? freelancerSettlementAmount;
  final DateTime? evidenceDeadline;
  final DateTime? createdAt;

  const DisputeEntity({
    required this.id,
    required this.contractId,
    required this.raisedByUserId,
    required this.reason,
    required this.status,
    required this.isAutoDisputed,
    required this.evidence,
    this.adminNotes,
    this.freelancerSettlementAmount,
    this.evidenceDeadline,
    this.createdAt,
  });

  bool canWithdraw(String currentUserId) {
    return raisedByUserId == currentUserId &&
        raisedByUserId != systemAdminUuid &&
        !isAutoDisputed &&
        (status == DisputeStatus.raised || status == DisputeStatus.underReview);
  }

  @override
  List<Object> get props => [
        id,
        contractId,
        raisedByUserId,
        reason,
        status,
        isAutoDisputed,
        evidence,
        if (adminNotes != null) adminNotes!,
        if (freelancerSettlementAmount != null) freelancerSettlementAmount!,
        if (evidenceDeadline != null) evidenceDeadline!,
        if (createdAt != null) createdAt!,
      ];
}
