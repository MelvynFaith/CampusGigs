import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/sse_client.dart';
import '../../../bid/domain/entities/bid_entity.dart';
import '../../application/usecases/create_task_usecase.dart';
import '../../application/usecases/get_open_tasks_usecase.dart';
import '../../application/usecases/get_task_detail_usecase.dart';
import '../../domain/repositories/task_repository.dart';
import 'task_event.dart';
import 'task_state.dart';

final class TaskBloc extends Bloc<TaskEvent, TaskState> {
  final GetOpenTasksUseCase getOpenTasksUseCase;
  final GetTaskDetailUseCase getTaskDetailUseCase;
  final CreateTaskUseCase createTaskUseCase;
  final SseClient sseClient;
  StreamSubscription<SseEvent>? _sseSubscription;

  TaskBloc({
    required this.getOpenTasksUseCase,
    required this.getTaskDetailUseCase,
    required this.createTaskUseCase,
    required this.sseClient,
  }) : super(const TaskInitial()) {
    on<TaskFeedLoadRequested>(_onFeedLoadRequested);
    on<TaskFeedNextPageRequested>(_onNextPageRequested);
    on<TaskSearchChanged>(_onSearchChanged);
    on<TaskFilterApplied>(_onFilterApplied);
    on<TaskCreateRequested>(_onCreateRequested);
    on<TaskDetailLoadRequested>(_onDetailLoadRequested);
    on<TaskSseConnectRequested>(_onSseConnectRequested);
    on<TaskSseEventReceived>(_onSseEventReceived);
  }

  Future<void> _onFeedLoadRequested(
    TaskFeedLoadRequested event,
    Emitter<TaskState> emit,
  ) async {
    final current = state;
    await _loadFirstPage(
      emit,
      category: current is TaskFeedSuccess ? current.category : null,
      searchQuery: current is TaskFeedSuccess ? current.searchQuery : '',
      sort: current is TaskFeedSuccess ? current.sort : TaskSort.latest,
      forceRefresh: event.forceRefresh,
    );
  }

  Future<void> _onSearchChanged(
    TaskSearchChanged event,
    Emitter<TaskState> emit,
  ) async {
    final current = state;
    await _loadFirstPage(
      emit,
      category: current is TaskFeedSuccess ? current.category : null,
      searchQuery: event.query.trim(),
      sort: current is TaskFeedSuccess ? current.sort : TaskSort.latest,
    );
  }

  Future<void> _onFilterApplied(
    TaskFilterApplied event,
    Emitter<TaskState> emit,
  ) async {
    final current = state;
    await _loadFirstPage(
      emit,
      category: event.category,
      searchQuery: current is TaskFeedSuccess ? current.searchQuery : '',
      sort: event.sort,
    );
  }

  Future<void> _onNextPageRequested(
    TaskFeedNextPageRequested event,
    Emitter<TaskState> emit,
  ) async {
    final current = state;
    if (current is! TaskFeedSuccess ||
        current.isLastPage ||
        current.isLoadingMore) {
      return;
    }
    emit(current.copyWith(isLoadingMore: true));

    final nextPage = current.page + 1;
    final result = await getOpenTasksUseCase(
      page: nextPage,
      category: current.category,
      search: current.searchQuery.isEmpty ? null : current.searchQuery,
      sort: current.sort,
    );
    result.fold(
      // Keep the loaded list, just stop the bottom spinner on failure.
      (failure) => emit(current.copyWith(isLoadingMore: false)),
      (pageData) => emit(
        current.copyWith(
          tasks: [...current.tasks, ...pageData.tasks],
          page: nextPage,
          isLastPage: pageData.isLast,
          isLoadingMore: false,
        ),
      ),
    );
  }

  /// Loads page 0 for the given filters. Shows the full-screen loader only
  /// when no feed is on screen yet; otherwise the current list stays visible
  /// until the new page arrives.
  Future<void> _loadFirstPage(
    Emitter<TaskState> emit, {
    required String? category,
    required String searchQuery,
    required TaskSort sort,
    bool forceRefresh = false,
  }) async {
    if (state is! TaskFeedSuccess) {
      emit(const TaskLoading());
    }
    final result = await getOpenTasksUseCase(
      page: 0,
      category: category,
      search: searchQuery.isEmpty ? null : searchQuery,
      sort: sort,
      forceRefresh: forceRefresh,
    );
    result.fold(
      (failure) => emit(TaskFailure(failure)),
      (pageData) => emit(
        TaskFeedSuccess(
          tasks: pageData.tasks,
          category: category,
          searchQuery: searchQuery,
          sort: sort,
          page: pageData.page,
          isLastPage: pageData.isLast,
        ),
      ),
    );
  }

  Future<void> _onCreateRequested(
    TaskCreateRequested event,
    Emitter<TaskState> emit,
  ) async {
    emit(const TaskLoading());
    final result = await createTaskUseCase(event.params);
    result.fold(
      (failure) => emit(TaskFailure(failure)),
      (task) => emit(TaskCreateSuccess(task)),
    );
  }

  Future<void> _onDetailLoadRequested(
    TaskDetailLoadRequested event,
    Emitter<TaskState> emit,
  ) async {
    emit(const TaskLoading());
    final result = await getTaskDetailUseCase(event.taskId);
    result.fold(
      (failure) => emit(TaskFailure(failure)),
      (task) => emit(TaskDetailSuccess(task)),
    );
  }

  Future<void> _onSseConnectRequested(
    TaskSseConnectRequested event,
    Emitter<TaskState> emit,
  ) async {
    await _sseSubscription?.cancel();
    _sseSubscription = sseClient.stream.listen(
      (event) => add(TaskSseEventReceived(event)),
    );
    sseClient.connect(event.taskId);
  }

  Future<void> _onSseEventReceived(
    TaskSseEventReceived event,
    Emitter<TaskState> emit,
  ) async {
    final currentState = state;
    if (currentState is! TaskDetailSuccess) {
      return;
    }

    if (event.event.type == SseEventType.reconnected ||
        event.event.type == SseEventType.taskStatusChanged) {
      final result = await getTaskDetailUseCase(currentState.task.id);
      result.fold((_) {}, (task) => emit(TaskDetailSuccess(task)));
      return;
    }

    if (event.event.type == SseEventType.bidSubmitted) {
      final bid = _bidFromSse(event.event.payload);
      final nextBids = [
        ...currentState.task.bids.where((known) => known.id != bid.id),
        bid,
      ]
        ..sort((a, b) => b.score.compareTo(a.score));
      emit(TaskDetailSuccess(currentState.task.copyWith(bids: nextBids)));
    }
  }

  BidEntity _bidFromSse(Map<String, dynamic> payload) {
    return BidEntity(
      id: (payload['bidId'] ?? payload['id'] ?? '').toString(),
      taskId: (payload['taskId'] ?? '').toString(),
      freelancerId: (payload['freelancerId'] ?? '').toString(),
      freelancerUsername:
          (payload['freelancerUsername'] ?? payload['freelancerName'] ?? 'Freelancer')
              .toString(),
      freelancerImageUrl: payload['freelancerImageUrl']?.toString(),
      freelancerReputation: _doubleFrom(
          payload['freelancerReputationScore'] ??
              payload['freelancerReputation'],
          1),
      amount: _doubleFrom(payload['amount'], 0),
      estimatedDays: _intFrom(payload['estimatedDays'], 1),
      bidScore: _doubleFrom(payload['bidScore'] ?? payload['scorePreview'] ?? payload['score'], 0),
      proposal: (payload['proposalPreview'] ?? payload['proposal'] ?? '')
          .toString(),
      status: (payload['status'] ?? 'SUBMITTED').toString(),
    );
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

  @override
  Future<void> close() async {
    await _sseSubscription?.cancel();
    sseClient.disconnect();
    return super.close();
  }
}
