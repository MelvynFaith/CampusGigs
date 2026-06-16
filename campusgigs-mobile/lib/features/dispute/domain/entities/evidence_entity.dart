import 'package:equatable/equatable.dart';

import 'evidence_attachment_entity.dart';

class EvidenceEntity extends Equatable {
  final String id;
  final String submittedByUserId;
  final String submittedByUsername;
  final String description;
  final List<EvidenceAttachmentEntity> attachments;
  final DateTime submittedAt;

  const EvidenceEntity({
    required this.id,
    required this.submittedByUserId,
    required this.submittedByUsername,
    required this.description,
    required this.attachments,
    required this.submittedAt,
  });

  @override
  List<Object> get props => [
        id,
        submittedByUserId,
        submittedByUsername,
        description,
        attachments,
        submittedAt,
      ];
}
