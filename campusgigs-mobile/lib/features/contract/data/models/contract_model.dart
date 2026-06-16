import '../../domain/entities/contract_entity.dart';
import 'milestone_model.dart';

final class ContractModel extends ContractEntity {
  const ContractModel({
    required super.id,
    required super.taskId,
    required super.title,
    required super.clientId,
    required super.freelancerId,
    required super.escrowTotal,
    required super.escrowReleased,
    required super.status,
    required super.isMilestoneBased,
    required super.remainingRevisions,
    super.createdAt,
    required super.milestones,
    super.deliveryNotes,
    super.deliveryAttachments,
  });

  factory ContractModel.fromJson(Map<String, dynamic> json) {
    final rawMilestones = json['milestones'];
    final milestones = rawMilestones is List
        ? rawMilestones
            .whereType<Map<String, dynamic>>()
            .map(MilestoneModel.fromJson)
            .toList(growable: false)
        : const <MilestoneModel>[];

    final rawAttachments = json['deliveryAttachments'];
    final deliveryAttachments = rawAttachments is List
        ? rawAttachments
            .whereType<Map<String, dynamic>>()
            .map(
              (a) => ContractAttachment(
                id: (a['id'] ?? '').toString(),
                fileName: (a['fileName'] ?? 'attachment').toString(),
                contentType:
                    (a['contentType'] ?? 'application/octet-stream').toString(),
                fileSize: _intFrom(a['fileSize'], 0),
                downloadUrl: (a['downloadUrl'] ?? '').toString(),
              ),
            )
            .toList(growable: false)
        : const <ContractAttachment>[];

    return ContractModel(
      id: (json['id'] ?? json['contractId'] ?? '').toString(),
      taskId: (json['taskId'] ?? '').toString(),
      title: (json['title'] ?? json['taskTitle'] ?? 'Contract').toString(),
      clientId: (json['clientId'] ?? '').toString(),
      freelancerId: (json['freelancerId'] ?? '').toString(),
      escrowTotal: _doubleFrom(
          json['escrowTotal'] ?? json['totalAmount'] ?? json['agreedAmount'],
          0),
      escrowReleased:
          _doubleFrom(json['escrowReleased'] ?? json['releasedAmount'], 0),
      status: _statusFrom(json['status']),
      isMilestoneBased:
          json['isMilestoneBased'] == true || json['milestoneBased'] == true,
      remainingRevisions: _intFrom(json['remainingRevisions'], 0),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()),
      milestones: milestones,
      deliveryNotes: (json['deliveryNotes'] ?? '').toString().isEmpty
          ? null
          : json['deliveryNotes'].toString(),
      deliveryAttachments: deliveryAttachments,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'taskId': taskId,
      'title': title,
      'clientId': clientId,
      'freelancerId': freelancerId,
      'escrowTotal': escrowTotal,
      'escrowReleased': escrowReleased,
      'status': status.name,
      'isMilestoneBased': isMilestoneBased,
      'remainingRevisions': remainingRevisions,
      'createdAt': createdAt?.toIso8601String(),
      'milestones': milestones
          .map(
            (milestone) => milestone is MilestoneModel
                ? milestone.toJson()
                : MilestoneModel(
                    id: milestone.id,
                    index: milestone.index,
                    title: milestone.title,
                    percentage: milestone.percentage,
                    status: milestone.status,
                  ).toJson(),
          )
          .toList(),
    };
  }

  static ContractStatus _statusFrom(Object? value) {
    final normalized = (value ?? 'ACTIVE').toString().toUpperCase();
    return switch (normalized) {
      'DELIVERED' => ContractStatus.delivered,
      'PENDING_REVIEW' => ContractStatus.pendingReview,
      'COMPLETED' => ContractStatus.completed,
      'DISPUTED' => ContractStatus.disputed,
      'AUTO_DISPUTED' => ContractStatus.autoDisputed,
      'REFUNDED' => ContractStatus.refunded,
      'PARTIALLY_SETTLED' => ContractStatus.partiallySettled,
      _ => ContractStatus.active,
    };
  }
}

double _doubleFrom(Object? value, double fallback) {
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

int _intFrom(Object? value, int fallback) {
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}
