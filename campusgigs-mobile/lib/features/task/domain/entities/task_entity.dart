import 'package:equatable/equatable.dart';

import '../../../bid/domain/entities/bid_entity.dart';
import '../../../contract/domain/entities/milestone_entity.dart';

enum TaskStatus {
  open,
  inProgress,
  pendingReview,
  completed,
  disputed,
  autoDisputed,
  cancelled,
  refunded,
  partiallySettled,
}

final class MilestoneDraft extends Equatable {
  final String title;
  final String description;
  final int percentage;
  final int orderIndex;

  const MilestoneDraft({
    required this.title,
    required this.description,
    required this.percentage,
    required this.orderIndex,
  });

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'percentage': percentage,
      'orderIndex': orderIndex,
    };
  }

  @override
  List<Object> get props => [title, description, percentage, orderIndex];
}

class TaskEntity extends Equatable {
  final String id;
  final String title;
  final String description;
  final String category;
  final double budget;
  final double budgetMin;
  final double budgetMax;
  final TaskStatus status;
  final String clientId;
  final String clientName;
  final double clientReputation;
  final int maxRevisions;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime deadline;
  final int bidCount;
  final bool isMilestoneBased;
  final List<MilestoneEntity> milestones;
  final List<BidEntity> bids;

  const TaskEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.budget,
    this.budgetMin = 0,
    this.budgetMax = 0,
    required this.status,
    required this.clientId,
    required this.clientName,
    required this.clientReputation,
    required this.maxRevisions,
    required this.createdAt,
    this.updatedAt,
    required this.deadline,
    this.bidCount = 0,
    this.isMilestoneBased = false,
    this.milestones = const [],
    this.bids = const [],
  });

  TaskEntity copyWith({
    List<BidEntity>? bids,
    TaskStatus? status,
    DateTime? deadline,
    DateTime? updatedAt,
    int? bidCount,
  }) {
    return TaskEntity(
      id: id,
      title: title,
      description: description,
      category: category,
      budget: budget,
      budgetMin: budgetMin,
      budgetMax: budgetMax,
      status: status ?? this.status,
      clientId: clientId,
      clientName: clientName,
      clientReputation: clientReputation,
      maxRevisions: maxRevisions,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deadline: deadline ?? this.deadline,
      bidCount: bidCount ?? this.bidCount,
      isMilestoneBased: isMilestoneBased,
      milestones: milestones,
      bids: bids ?? this.bids,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        description,
        category,
        budget,
        budgetMin,
        budgetMax,
        status,
        clientId,
        clientName,
        clientReputation,
        maxRevisions,
        createdAt,
        updatedAt,
        deadline,
        bidCount,
        isMilestoneBased,
        milestones,
        bids,
      ];
}
