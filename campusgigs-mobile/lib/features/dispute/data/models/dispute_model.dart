import '../../domain/entities/dispute_entity.dart';
import '../../domain/entities/evidence_attachment_entity.dart';
import '../../domain/entities/evidence_entity.dart';

final class EvidenceAttachmentModel extends EvidenceAttachmentEntity {
  const EvidenceAttachmentModel({
    required super.id,
    required super.fileName,
    required super.contentType,
    required super.fileSize,
    required super.downloadUrl,
  });

  factory EvidenceAttachmentModel.fromJson(Map<String, dynamic> json) {
    return EvidenceAttachmentModel(
      id: (json['id'] ?? '').toString(),
      fileName: (json['fileName'] ?? 'attachment').toString(),
      contentType:
          (json['contentType'] ?? 'application/octet-stream').toString(),
      fileSize: _intFrom(json['fileSize']),
      downloadUrl: (json['downloadUrl'] ?? '').toString(),
    );
  }

  static int _intFrom(Object? value) {
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}

final class EvidenceModel extends EvidenceEntity {
  const EvidenceModel({
    required super.id,
    required super.submittedByUserId,
    required super.submittedByUsername,
    required super.description,
    required super.attachments,
    required super.submittedAt,
  });

  factory EvidenceModel.fromJson(Map<String, dynamic> json) {
    final rawAttachments = json['attachments'];
    final attachments = rawAttachments is List
        ? rawAttachments
            .whereType<Map<String, dynamic>>()
            .map(EvidenceAttachmentModel.fromJson)
            .toList(growable: false)
        : const <EvidenceAttachmentModel>[];

    return EvidenceModel(
      id: (json['id'] ?? json['evidenceId'] ?? '').toString(),
      submittedByUserId:
          (json['submittedByUserId'] ?? json['userId'] ?? '').toString(),
      submittedByUsername:
          (json['submittedByUsername'] ?? json['username'] ?? 'User')
              .toString(),
      description: (json['description'] ?? '').toString(),
      attachments: attachments,
      submittedAt: DateTime.tryParse((json['submittedAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

final class DisputeModel extends DisputeEntity {
  const DisputeModel({
    required super.id,
    required super.contractId,
    required super.raisedByUserId,
    required super.reason,
    required super.status,
    required super.isAutoDisputed,
    required super.evidence,
    super.adminNotes,
    super.freelancerSettlementAmount,
    super.evidenceDeadline,
    super.createdAt,
  });

  factory DisputeModel.fromJson(Map<String, dynamic> json) {
    final rawEvidence = json['evidence'] ?? json['evidenceList'];
    final evidence = rawEvidence is List
        ? rawEvidence
            .whereType<Map>()
            .map((item) => EvidenceModel.fromJson(
                  Map<String, dynamic>.from(item),
                ))
            .toList(growable: false)
        : const <EvidenceModel>[];

    return DisputeModel(
      id: (json['id'] ?? json['disputeId'] ?? '').toString(),
      contractId: (json['contractId'] ?? '').toString(),
      raisedByUserId: (json['raisedByUserId'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      status: _statusFrom(json['status']),
      isAutoDisputed: json['isAutoDisputed'] == true ||
          (json['status'] ?? '').toString().toUpperCase() == 'AUTO_DISPUTED',
      evidence: evidence,
      adminNotes: json['adminNotes']?.toString(),
      freelancerSettlementAmount:
          _doubleFrom(json['freelancerSettlementAmount']),
      evidenceDeadline:
          DateTime.tryParse((json['evidenceDeadline'] ?? '').toString()),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()),
    );
  }

  static DisputeStatus _statusFrom(Object? value) {
    final normalized = (value ?? 'RAISED')
        .toString()
        .replaceAllMapped(
          RegExp(r'(?<=[a-z])[A-Z]'),
          (match) => '_${match.group(0)}',
        )
        .toUpperCase();
    return switch (normalized) {
      'UNDER_REVIEW' => DisputeStatus.underReview,
      'EVIDENCE_COLLECTION' => DisputeStatus.evidenceCollection,
      'DELIBERATING' => DisputeStatus.deliberating,
      'RESOLVED_CLIENT' => DisputeStatus.resolvedClient,
      'RESOLVED_FREELANCER' => DisputeStatus.resolvedFreelancer,
      'RESOLVED_PARTIAL' => DisputeStatus.resolvedPartial,
      'WITHDRAWN' => DisputeStatus.withdrawn,
      'AUTO_DISPUTED' => DisputeStatus.autoDisputed,
      _ => DisputeStatus.raised,
    };
  }
}

double? _doubleFrom(Object? value) {
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value?.toString() ?? '');
}
