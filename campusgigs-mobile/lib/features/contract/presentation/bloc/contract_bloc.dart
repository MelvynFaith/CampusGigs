import 'package:flutter_bloc/flutter_bloc.dart';

import '../../application/usecases/accept_delivery_usecase.dart';
import '../../application/usecases/accept_milestone_usecase.dart';
import '../../application/usecases/get_contract_usecase.dart';
import '../../application/usecases/mark_delivered_usecase.dart';
import '../../application/usecases/request_revision_usecase.dart';
import '../../application/usecases/deliver_milestone_usecase.dart';
import '../../domain/entities/contract_entity.dart';
import 'contract_event.dart';
import 'contract_state.dart';

final class ContractBloc extends Bloc<ContractEvent, ContractState> {
  final GetContractUseCase getContractUseCase;
  final MarkDeliveredUseCase markDeliveredUseCase;
  final AcceptDeliveryUseCase acceptDeliveryUseCase;
  final RequestRevisionUseCase requestRevisionUseCase;
  final AcceptMilestoneUseCase acceptMilestoneUseCase;
  final DeliverMilestoneUseCase deliverMilestoneUseCase;

  ContractBloc({
    required this.getContractUseCase,
    required this.markDeliveredUseCase,
    required this.acceptDeliveryUseCase,
    required this.requestRevisionUseCase,
    required this.acceptMilestoneUseCase,
    required this.deliverMilestoneUseCase,
  }) : super(const ContractInitial()) {
    on<ContractLoadRequested>(_onLoadRequested);
    on<ContractMarkDeliveredRequested>(_onMarkDeliveredRequested);
    on<ContractAcceptDeliveryRequested>(_onAcceptDeliveryRequested);
    on<ContractRevisionRequested>(_onRevisionRequested);
    on<ContractMilestoneAcceptRequested>(_onMilestoneAcceptRequested);
    on<ContractMilestoneDeliverRequested>(_onMilestoneDeliverRequested);
    on<ContractMarkDeliveredWithNotesRequested>(_onMarkDeliveredWithNotes);
  }

  Future<void> _onLoadRequested(
    ContractLoadRequested event,
    Emitter<ContractState> emit,
  ) async {
    emit(const ContractLoading());
    final result = await getContractUseCase(event.contractId);
    result.fold(
      (failure) => emit(ContractFailure(failure)),
      (contract) => emit(ContractSuccess(contract)),
    );
  }

  Future<void> _onMarkDeliveredRequested(
    ContractMarkDeliveredRequested event,
    Emitter<ContractState> emit,
  ) async {
    await _emitMutation(emit, markDeliveredUseCase(event.contractId));
  }

  Future<void> _onAcceptDeliveryRequested(
    ContractAcceptDeliveryRequested event,
    Emitter<ContractState> emit,
  ) async {
    await _emitMutation(emit, acceptDeliveryUseCase(event.contractId));
  }

  Future<void> _onRevisionRequested(
    ContractRevisionRequested event,
    Emitter<ContractState> emit,
  ) async {
    await _emitMutation(
      emit,
      requestRevisionUseCase(event.contractId, event.reason),
    );
  }

  Future<void> _onMilestoneAcceptRequested(
    ContractMilestoneAcceptRequested event,
    Emitter<ContractState> emit,
  ) async {
    await _emitMutation(emit, acceptMilestoneUseCase(event.params));
  }

  Future<void> _emitMutation(
    Emitter<ContractState> emit,
    Future<dynamic> future,
  ) async {
    emit(const ContractLoading());
    final result = await future;
    await result.fold(
      (failure) async => emit(ContractFailure(failure)),
      (contract) async => _reloadAfterMutation(contract, emit),
    );
  }

  Future<void> _reloadAfterMutation(
    ContractEntity contract,
    Emitter<ContractState> emit,
  ) async {
    final refreshed = await getContractUseCase(contract.id);
    refreshed.fold(
      (failure) => emit(ContractFailure(failure)),
      (updatedContract) => emit(ContractSuccess(updatedContract)),
    );
  }

  Future<void> _onMilestoneDeliverRequested(
    ContractMilestoneDeliverRequested event,
    Emitter<ContractState> emit,
  ) async {
    await _emitMutation(
      emit,
      deliverMilestoneUseCase(DeliverMilestoneParams(
        contractId: event.contractId,
        milestoneId: event.milestoneId,
        notes: event.notes,
        attachmentUrl: event.attachmentUrl,
      )),
    );
  }

  Future<void> _onMarkDeliveredWithNotes(
    ContractMarkDeliveredWithNotesRequested event,
    Emitter<ContractState> emit,
  ) async {
    await _emitMutation(
      emit,
      markDeliveredUseCase(
        event.contractId,
        notes: event.notes,
        files: event.files,
      ),
    );
  }
}
