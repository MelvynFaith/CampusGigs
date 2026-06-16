import 'package:equatable/equatable.dart';

import '../../../../core/network/sse_client.dart';
import '../../domain/repositories/task_repository.dart';
// TaskSort, CreateTaskParams come from task_repository.dart.

sealed class TaskEvent extends Equatable {
  const TaskEvent();

  @override
  List<Object?> get props => [];
}

final class TaskFeedLoadRequested extends TaskEvent {
  final bool forceRefresh;

  const TaskFeedLoadRequested({this.forceRefresh = false});

  @override
  List<Object> get props => [forceRefresh];
}

/// Infinite-scroll trigger: append the next page to the current feed.
final class TaskFeedNextPageRequested extends TaskEvent {
  const TaskFeedNextPageRequested();
}

/// Debounced search term changed; resets the feed to page 0.
final class TaskSearchChanged extends TaskEvent {
  final String query;

  const TaskSearchChanged(this.query);

  @override
  List<Object> get props => [query];
}

/// Filter bottom sheet applied/reset; resets the feed to page 0.
/// A null [category] means "All"; reset passes null + [TaskSort.latest].
final class TaskFilterApplied extends TaskEvent {
  final String? category;
  final TaskSort sort;

  const TaskFilterApplied({this.category, this.sort = TaskSort.latest});

  @override
  List<Object?> get props => [category, sort];
}

final class TaskCreateRequested extends TaskEvent {
  final CreateTaskParams params;

  const TaskCreateRequested(this.params);

  @override
  List<Object> get props => [params];
}

final class TaskDetailLoadRequested extends TaskEvent {
  final String taskId;

  const TaskDetailLoadRequested(this.taskId);

  @override
  List<Object> get props => [taskId];
}

final class TaskSseConnectRequested extends TaskEvent {
  final String taskId;
  final String jwt;

  const TaskSseConnectRequested({
    required this.taskId,
    required this.jwt,
  });

  @override
  List<Object> get props => [taskId, jwt];
}

final class TaskSseEventReceived extends TaskEvent {
  final SseEvent event;

  const TaskSseEventReceived(this.event);

  @override
  List<Object> get props => [event];
}
