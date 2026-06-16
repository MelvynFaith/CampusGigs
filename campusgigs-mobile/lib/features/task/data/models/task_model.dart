import '../../../bid/data/models/bid_model.dart';
import '../../../contract/data/models/milestone_model.dart';
import '../../domain/entities/task_entity.dart';

final class TaskModel extends TaskEntity {
  const TaskModel({
    required super.id,
    required super.title,
    required super.description,
    required super.category,
    required super.budget,
    super.budgetMin,
    super.budgetMax,
    required super.status,
    required super.clientId,
    required super.clientName,
    required super.clientReputation,
    required super.maxRevisions,
    required super.createdAt,
    super.updatedAt,
    required super.deadline,
    super.bidCount = 0,
    super.isMilestoneBased,
    super.milestones,
    super.bids,
  });

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    final rawBids = json['bids'];
    final bids = rawBids is List
        ? rawBids
            .whereType<Map<String, dynamic>>()
            .map(BidModel.fromJson)
            .toList(growable: false)
        : const <BidModel>[];

    final rawMilestones = json['milestones'];
    final milestones = rawMilestones is List
        ? rawMilestones
            .whereType<Map<String, dynamic>>()
            .map(MilestoneModel.fromJson)
            .toList(growable: false)
        : const <MilestoneModel>[];

    return TaskModel(
      id: (json['id'] ?? json['taskId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      category: (json['category'] ?? 'General').toString(),
      budget: _doubleFrom(
          json['budgetMax'] ?? json['budgetMin'] ?? json['budget'], 0),
      budgetMin: _doubleFrom(json['budgetMin'] ?? json['budget'], 0),
      budgetMax: _doubleFrom(
          json['budgetMax'] ?? json['budgetMin'] ?? json['budget'], 0),
      status: _statusFrom(json['status']),
      clientId: (json['clientId'] ?? '').toString(),
      clientName: (json['clientName'] ?? 'Client').toString(),
      clientReputation: _doubleFrom(json['clientReputation'], 1),
      maxRevisions: _intFrom(json['maxRevisions'], 3),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()),
      deadline: DateTime.tryParse((json['deadline'] ?? '').toString()) ??
          DateTime.now(),
      bidCount: _intFrom(json['bidCount'], 0),
      isMilestoneBased:
          (json['isMilestoneBased'] ?? json['milestoneBased']) == true,
      milestones: milestones,
      bids: bids,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'budget': budget,
      'budgetMin': budgetMin,
      'budgetMax': budgetMax,
      'status': status.name,
      'clientId': clientId,
      'clientName': clientName,
      'clientReputation': clientReputation,
      'maxRevisions': maxRevisions,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'deadline': deadline.toIso8601String(),
      'isMilestoneBased': isMilestoneBased,
      'milestones': milestones
          .map(
            (m) => {
              'id': m.id,
              'index': m.index,
              'title': m.title,
              'percentage': m.percentage,
              'status': m.status.name,
            },
          )
          .toList(),
      'bids': bids
          .map(
            (bid) => bid is BidModel
                ? bid.toJson()
                : BidModel(
                    id: bid.id,
                    taskId: bid.taskId,
                    freelancerId: bid.freelancerId,
                    freelancerUsername: bid.freelancerUsername,
                    freelancerImageUrl: bid.freelancerImageUrl,
                    freelancerReputation: bid.freelancerReputation,
                    amount: bid.amount,
                    estimatedDays: bid.estimatedDays,
                    bidScore: bid.bidScore,
                    proposal: bid.proposal,
                    status: bid.status,
                  ).toJson(),
          )
          .toList(),
    };
  }

  static TaskStatus _statusFrom(Object? value) {
    final normalized = (value ?? 'OPEN').toString().toUpperCase();
    return switch (normalized) {
      'IN_PROGRESS' => TaskStatus.inProgress,
      'PENDING_REVIEW' => TaskStatus.pendingReview,
      'COMPLETED' => TaskStatus.completed,
      'DISPUTED' => TaskStatus.disputed,
      'AUTO_DISPUTED' => TaskStatus.autoDisputed,
      'CANCELLED' => TaskStatus.cancelled,
      'REFUNDED' => TaskStatus.refunded,
      'PARTIALLY_SETTLED' => TaskStatus.partiallySettled,
      _ => TaskStatus.open,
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
