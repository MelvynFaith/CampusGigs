import '../../domain/entities/milestone_entity.dart';

final class MilestoneModel extends MilestoneEntity {
  const MilestoneModel({
    required super.id,
    required super.index,
    required super.title,
    required super.percentage,
    required super.status,
  });

  factory MilestoneModel.fromJson(Map<String, dynamic> json) {
    return MilestoneModel(
      id: (json['id'] ?? json['milestoneId'] ?? '').toString(),
      index: _intFrom(
          json['index'] ?? json['milestoneIndex'] ?? json['orderIndex'], 0),
      title: (json['title'] ?? '').toString(),
      percentage: _intFrom(json['percentage'], 0),
      status: _statusFrom(json['status']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'index': index,
      'title': title,
      'percentage': percentage,
      'status': status.name,
    };
  }

  static MilestoneStatus _statusFrom(Object? value) {
    final normalized = (value ?? 'PENDING').toString().toUpperCase();
    return switch (normalized) {
      'DELIVERED' => MilestoneStatus.delivered,
      'REVISION_REQUESTED' => MilestoneStatus.revisionRequested,
      'ACCEPTED' => MilestoneStatus.accepted,
      _ => MilestoneStatus.pending,
    };
  }
}

int _intFrom(Object? value, int fallback) {
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}
