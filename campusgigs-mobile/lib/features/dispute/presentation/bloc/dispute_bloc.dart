import 'package:flutter_bloc/flutter_bloc.dart';

import '../../application/usecases/get_dispute_usecase.dart';
import '../../application/usecases/raise_dispute_usecase.dart';
import '../../application/usecases/submit_evidence_usecase.dart';
import '../../application/usecases/withdraw_dispute_usecase.dart';
import '../../domain/entities/dispute_entity.dart';
import 'dispute_event.dart';
import 'dispute_state.dart';

final class DisputeBloc extends Bloc<DisputeEvent, DisputeState> {
  final GetDisputeUseCase getDisputeUseCase;
  final RaiseDisputeUseCase raiseDisputeUseCase;
  final SubmitEvidenceUseCase submitEvidenceUseCase;
  final WithdrawDisputeUseCase withdrawDisputeUseCase;

  DisputeBloc({
    required this.getDisputeUseCase,
    required this.raiseDisputeUseCase,
    required this.submitEvidenceUseCase,
    required this.withdrawDisputeUseCase,
  }) : super(const DisputeInitial()) {
    on<DisputeLoadRequested>(_onLoadRequested);
    on<DisputeRaiseRequested>(_onRaiseRequested);
    on<DisputeEvidenceSubmitRequested>(_onEvidenceSubmitRequested);
    on<DisputeWithdrawRequested>(_onWithdrawRequested);
  }

  Future<void> _onLoadRequested(
    DisputeLoadRequested event,
    Emitter<DisputeState> emit,
  ) async {
    final previous = state is DisputeSuccess
        ? (state as DisputeSuccess).dispute
        : state is DisputeFailure
            ? (state as DisputeFailure).previous
            : null;
    emit(DisputeLoading(previous: previous));
    final result = await getDisputeUseCase(event.disputeId);
    result.fold(
      (failure) => emit(DisputeFailure(failure, previous: previous)),
      (dispute) => emit(DisputeSuccess(dispute)),
    );
  }

  Future<void> _onRaiseRequested(
    DisputeRaiseRequested event,
    Emitter<DisputeState> emit,
  ) async {
    final previous = _currentDispute;
    emit(DisputeLoading(previous: previous));
    final result = await raiseDisputeUseCase(event.params);
    result.fold(
      (failure) => emit(DisputeFailure(failure, previous: previous)),
      (dispute) => emit(DisputeSuccess(dispute)),
    );
  }

  Future<void> _onEvidenceSubmitRequested(
    DisputeEvidenceSubmitRequested event,
    Emitter<DisputeState> emit,
  ) async {
    final previous = _currentDispute;
    emit(DisputeLoading(previous: previous));
    final result = await submitEvidenceUseCase(event.params);
    await result.fold(
      (failure) async => emit(DisputeFailure(failure, previous: previous)),
      (dispute) => _reloadAfterMutation(dispute.id, previous, emit),
    );
  }

  Future<void> _onWithdrawRequested(
    DisputeWithdrawRequested event,
    Emitter<DisputeState> emit,
  ) async {
    final previous = _currentDispute;
    emit(DisputeLoading(previous: previous));
    final result = await withdrawDisputeUseCase(event.disputeId);
    await result.fold(
      (failure) async => emit(DisputeFailure(failure, previous: previous)),
      (dispute) => _reloadAfterMutation(dispute.id, previous, emit),
    );
  }

  Future<void> _reloadAfterMutation(
    String disputeId,
    DisputeEntity? previous,
    Emitter<DisputeState> emit,
  ) async {
    final refreshed = await getDisputeUseCase(disputeId);
    refreshed.fold(
      (failure) => emit(DisputeFailure(failure, previous: previous)),
      (dispute) => emit(DisputeSuccess(dispute)),
    );
  }

  DisputeEntity? get _currentDispute {
    final currentState = state;
    return switch (currentState) {
      DisputeSuccess() => currentState.dispute,
      DisputeLoading() => currentState.previous,
      DisputeFailure() => currentState.previous,
      _ => null,
    };
  }
}
