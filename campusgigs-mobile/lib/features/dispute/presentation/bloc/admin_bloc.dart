import 'package:flutter_bloc/flutter_bloc.dart';

import '../../application/usecases/assign_dispute_usecase.dart';
import '../../application/usecases/deliberate_dispute_usecase.dart';
import '../../application/usecases/get_dispute_usecase.dart';
import '../../application/usecases/open_evidence_window_usecase.dart';
import '../../application/usecases/resolve_dispute_usecase.dart';
import '../../domain/entities/dispute_entity.dart';
import 'admin_event.dart';
import 'admin_state.dart';

final class AdminBloc extends Bloc<AdminEvent, AdminState> {
  final GetDisputeUseCase getDisputeUseCase;
  final AssignDisputeUseCase assignDisputeUseCase;
  final OpenEvidenceWindowUseCase openEvidenceWindowUseCase;
  final DeliberateDisputeUseCase deliberateDisputeUseCase;
  final ResolveDisputeUseCase resolveDisputeUseCase;

  AdminBloc({
    required this.getDisputeUseCase,
    required this.assignDisputeUseCase,
    required this.openEvidenceWindowUseCase,
    required this.deliberateDisputeUseCase,
    required this.resolveDisputeUseCase,
  }) : super(const AdminInitial()) {
    on<AdminDisputeLoadRequested>(_onLoadRequested);
    on<AdminDisputeAssignRequested>(_onAssignRequested);
    on<AdminEvidenceWindowOpenRequested>(_onEvidenceWindowOpenRequested);
    on<AdminDeliberationRequested>(_onDeliberationRequested);
    on<AdminDisputeResolveRequested>(_onResolveRequested);
  }

  Future<void> _onLoadRequested(
    AdminDisputeLoadRequested event,
    Emitter<AdminState> emit,
  ) async {
    final previous = _currentDispute;
    emit(AdminLoading(previous: previous));
    final result = await getDisputeUseCase(event.disputeId);
    result.fold(
      (failure) => emit(AdminFailure(failure, previous: previous)),
      (dispute) => emit(AdminSuccess(dispute)),
    );
  }

  Future<void> _onAssignRequested(
    AdminDisputeAssignRequested event,
    Emitter<AdminState> emit,
  ) async {
    final previous = _currentDispute;
    emit(AdminLoading(previous: previous));
    final result = await assignDisputeUseCase(event.disputeId);
    await result.fold(
      (failure) async => emit(AdminFailure(failure, previous: previous)),
      (dispute) => _reloadAfterMutation(dispute.id, previous, emit),
    );
  }

  Future<void> _onEvidenceWindowOpenRequested(
    AdminEvidenceWindowOpenRequested event,
    Emitter<AdminState> emit,
  ) async {
    final previous = _currentDispute;
    emit(AdminLoading(previous: previous));
    final result = await openEvidenceWindowUseCase(event.disputeId);
    await result.fold(
      (failure) async => emit(AdminFailure(failure, previous: previous)),
      (dispute) => _reloadAfterMutation(dispute.id, previous, emit),
    );
  }

  Future<void> _onDeliberationRequested(
    AdminDeliberationRequested event,
    Emitter<AdminState> emit,
  ) async {
    final previous = _currentDispute;
    emit(AdminLoading(previous: previous));
    final result = await deliberateDisputeUseCase(event.disputeId);
    await result.fold(
      (failure) async => emit(AdminFailure(failure, previous: previous)),
      (dispute) => _reloadAfterMutation(dispute.id, previous, emit),
    );
  }

  Future<void> _onResolveRequested(
    AdminDisputeResolveRequested event,
    Emitter<AdminState> emit,
  ) async {
    final previous = _currentDispute;
    emit(AdminLoading(previous: previous));
    final result = await resolveDisputeUseCase(event.params);
    await result.fold(
      (failure) async => emit(AdminFailure(failure, previous: previous)),
      (dispute) => _reloadAfterMutation(dispute.id, previous, emit),
    );
  }

  Future<void> _reloadAfterMutation(
    String disputeId,
    DisputeEntity? previous,
    Emitter<AdminState> emit,
  ) async {
    final refreshed = await getDisputeUseCase(disputeId);
    refreshed.fold(
      (failure) => emit(AdminFailure(failure, previous: previous)),
      (dispute) => emit(AdminSuccess(dispute)),
    );
  }

  DisputeEntity? get _currentDispute {
    final currentState = state;
    return switch (currentState) {
      AdminSuccess() => currentState.dispute,
      AdminLoading() => currentState.previous,
      AdminFailure() => currentState.previous,
      _ => null,
    };
  }
}
