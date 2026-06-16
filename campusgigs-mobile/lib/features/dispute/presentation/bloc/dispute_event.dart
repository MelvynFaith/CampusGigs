import 'package:equatable/equatable.dart';

import '../../domain/repositories/dispute_repository.dart';

sealed class DisputeEvent extends Equatable {
  const DisputeEvent();

  @override
  List<Object> get props => [];
}

final class DisputeLoadRequested extends DisputeEvent {
  final String disputeId;

  const DisputeLoadRequested(this.disputeId);

  @override
  List<Object> get props => [disputeId];
}

final class DisputeRaiseRequested extends DisputeEvent {
  final RaiseDisputeParams params;

  const DisputeRaiseRequested(this.params);

  @override
  List<Object> get props => [params];
}

final class DisputeEvidenceSubmitRequested extends DisputeEvent {
  final SubmitEvidenceParams params;

  const DisputeEvidenceSubmitRequested(this.params);

  @override
  List<Object> get props => [params];
}

final class DisputeWithdrawRequested extends DisputeEvent {
  final String disputeId;

  const DisputeWithdrawRequested(this.disputeId);

  @override
  List<Object> get props => [disputeId];
}
