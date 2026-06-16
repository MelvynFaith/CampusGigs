import 'package:equatable/equatable.dart';

enum MilestoneStatus {
  pending,
  delivered,
  revisionRequested,
  accepted,
}

class MilestoneEntity extends Equatable {
  final String id;
  final int index;
  final String title;
  final int percentage;
  final MilestoneStatus status;

  const MilestoneEntity({
    required this.id,
    required this.index,
    required this.title,
    required this.percentage,
    required this.status,
  });

  @override
  List<Object> get props => [id, index, title, percentage, status];
}
