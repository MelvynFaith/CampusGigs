import 'package:equatable/equatable.dart';

import '../../../../core/attachments/attachment_upload.dart';
import '../../application/usecases/accept_milestone_usecase.dart';

sealed class ContractEvent extends Equatable {
  const ContractEvent();

  @override
  List<Object> get props => [];
}

final class ContractLoadRequested extends ContractEvent {
  final String contractId;

  const ContractLoadRequested(this.contractId);

  @override
  List<Object> get props => [contractId];
}

final class ContractMarkDeliveredRequested extends ContractEvent {
  final String contractId;

  const ContractMarkDeliveredRequested(this.contractId);

  @override
  List<Object> get props => [contractId];
}

final class ContractAcceptDeliveryRequested extends ContractEvent {
  final String contractId;

  const ContractAcceptDeliveryRequested(this.contractId);

  @override
  List<Object> get props => [contractId];
}

final class ContractRevisionRequested extends ContractEvent {
  final String contractId;

  final String reason;

  const ContractRevisionRequested(this.contractId, this.reason);

  @override
  List<Object> get props => [contractId, reason];
}

final class ContractMilestoneAcceptRequested extends ContractEvent {
  final AcceptMilestoneParams params;

  const ContractMilestoneAcceptRequested(this.params);

  @override
  List<Object> get props => [params];
}

final class ContractMilestoneDeliverRequested extends ContractEvent {
  final String contractId;
  final String milestoneId;
  final String notes;
  final String attachmentUrl;

  const ContractMilestoneDeliverRequested({
    required this.contractId,
    required this.milestoneId,
    required this.notes,
    required this.attachmentUrl,
  });

  @override
  List<Object> get props => [contractId, milestoneId, notes, attachmentUrl];
}

final class ContractMarkDeliveredWithNotesRequested extends ContractEvent {
  final String contractId;
  final String notes;
  final List<AttachmentUpload> files;

  const ContractMarkDeliveredWithNotesRequested({
    required this.contractId,
    required this.notes,
    this.files = const [],
  });

  @override
  List<Object> get props => [contractId, notes, files];
}
