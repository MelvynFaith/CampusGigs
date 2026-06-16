import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/task_entity.dart';
import '../../domain/repositories/task_repository.dart';

sealed class TaskState extends Equatable {
  const TaskState();

  @override
  List<Object?> get props => [];
}

final class TaskInitial extends TaskState {
  const TaskInitial();
}

final class TaskLoading extends TaskState {
  const TaskLoading();
}

final class TaskFeedSuccess extends TaskState {
  final List<TaskEntity> tasks;
  final String? category;
  final String searchQuery;
  final TaskSort sort;
  final int page;
  final bool isLastPage;
  final bool isLoadingMore;

  const TaskFeedSuccess({
    required this.tasks,
    this.category,
    this.searchQuery = '',
    this.sort = TaskSort.latest,
    this.page = 0,
    this.isLastPage = false,
    this.isLoadingMore = false,
  });

  bool get hasActiveFilters => category != null || sort != TaskSort.latest;

  TaskFeedSuccess copyWith({
    List<TaskEntity>? tasks,
    String? category,
    bool clearCategory = false,
    String? searchQuery,
    TaskSort? sort,
    int? page,
    bool? isLastPage,
    bool? isLoadingMore,
  }) {
    return TaskFeedSuccess(
      tasks: tasks ?? this.tasks,
      category: clearCategory ? null : (category ?? this.category),
      searchQuery: searchQuery ?? this.searchQuery,
      sort: sort ?? this.sort,
      page: page ?? this.page,
      isLastPage: isLastPage ?? this.isLastPage,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }

  @override
  List<Object?> get props => [
        tasks,
        category,
        searchQuery,
        sort,
        page,
        isLastPage,
        isLoadingMore,
      ];
}

final class TaskDetailSuccess extends TaskState {
  final TaskEntity task;

  const TaskDetailSuccess(this.task);

  @override
  List<Object> get props => [task];
}

final class TaskCreateSuccess extends TaskState {
  final TaskEntity task;

  const TaskCreateSuccess(this.task);

  @override
  List<Object> get props => [task];
}

final class TaskFailure extends TaskState {
  final Failure failure;

  const TaskFailure(this.failure);

  @override
  List<Object> get props => [failure];
}
