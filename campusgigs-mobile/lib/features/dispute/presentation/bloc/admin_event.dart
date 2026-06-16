import 'package:equatable/equatable.dart';

import '../../domain/repositories/dispute_repository.dart';

sealed class AdminEvent extends Equatable {
  const AdminEvent();

  @override
  List<Object> get props => [];
}

final class AdminDisputeLoadRequested extends AdminEvent {
  final String disputeId;

  const AdminDisputeLoadRequested(this.disputeId);

  @override
  List<Object> get props => [disputeId];
}

final class AdminDisputeAssignRequested extends AdminEvent {
  final String disputeId;

  const AdminDisputeAssignRequested(this.disputeId);

  @override
  List<Object> get props => [disputeId];
}

final class AdminEvidenceWindowOpenRequested extends AdminEvent {
  final String disputeId;

  const AdminEvidenceWindowOpenRequested(this.disputeId);

  @override
  List<Object> get props => [disputeId];
}

final class AdminDeliberationRequested extends AdminEvent {
  final String disputeId;

  const AdminDeliberationRequested(this.disputeId);

  @override
  List<Object> get props => [disputeId];
}

final class AdminDisputeResolveRequested extends AdminEvent {
  final ResolveDisputeParams params;

  const AdminDisputeResolveRequested(this.params);

  @override
  List<Object> get props => [params];
}
