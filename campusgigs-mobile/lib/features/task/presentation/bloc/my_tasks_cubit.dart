import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/task_entity.dart';
import '../../domain/repositories/task_repository.dart';

enum TaskStatusFilter {
  all('All'),
  open('Open'),
  inProgress('In Progress'),
  completed('Completed'),
  cancelled('Cancelled');

  const TaskStatusFilter(this.label);

  final String label;

  bool matches(TaskEntity task) {
    return switch (this) {
      TaskStatusFilter.all => true,
      TaskStatusFilter.open => task.status == TaskStatus.open,
      TaskStatusFilter.inProgress => task.status == TaskStatus.inProgress,
      TaskStatusFilter.completed => task.status == TaskStatus.completed,
      TaskStatusFilter.cancelled => task.status == TaskStatus.cancelled,
    };
  }
}

/// Loads the whole list once. Search, filters, sorting and paging are local.
final class MyTasksCubit extends Cubit<MyTasksState> {
  static const int pageSize = 20;

  final TaskRepository repository;

  MyTasksCubit(this.repository) : super(const MyTasksState());

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, clearFailure: true));
    final result = await repository.getMyTasks();
    if (isClosed) {
      return;
    }
    emit(
      result.fold(
        (failure) => state.copyWith(isLoading: false, failure: failure),
        (tasks) => state.copyWith(isLoading: false, tasks: tasks),
      ),
    );
  }

  void showMore() {
    if (state.canShowMore) {
      emit(state.copyWith(visibleLimit: state.visibleLimit + pageSize));
    }
  }

  void applyFilters({
    required TaskStatusFilter status,
    required String? category,
    required TaskSort sort,
  }) {
    emit(
      state.copyWith(
        statusFilter: status,
        category: category,
        clearCategory: category == null,
        sort: sort,
        visibleLimit: pageSize,
        clearFailure: true,
      ),
    );
  }

  void search(String query) {
    emit(
      state.copyWith(
        searchQuery: query.trim(),
        visibleLimit: pageSize,
        clearFailure: true,
      ),
    );
  }
}

final class MyTasksState {
  final List<TaskEntity> tasks;
  final TaskStatusFilter statusFilter;
  final String? category;
  final TaskSort sort;
  final String searchQuery;
  final int visibleLimit;
  final bool isLoading;
  final Failure? failure;

  const MyTasksState({
    this.tasks = const [],
    this.statusFilter = TaskStatusFilter.all,
    this.category,
    this.sort = TaskSort.latest,
    this.searchQuery = '',
    this.visibleLimit = MyTasksCubit.pageSize,
    this.isLoading = false,
    this.failure,
  });

  List<TaskEntity> get _matching {
    final query = searchQuery.toLowerCase();
    return tasks
        .where((item) =>
            statusFilter.matches(item) &&
            (category == null || item.category == category) &&
            item.title.toLowerCase().contains(query))
        .toList(growable: false)
      ..sort(_compare);
  }

  List<TaskEntity> get visibleTasks {
    return _matching.take(visibleLimit).toList(growable: false);
  }

  bool get canShowMore => _matching.length > visibleLimit;

  MyTasksState copyWith({
    List<TaskEntity>? tasks,
    TaskStatusFilter? statusFilter,
    String? category,
    bool clearCategory = false,
    TaskSort? sort,
    String? searchQuery,
    int? visibleLimit,
    bool? isLoading,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return MyTasksState(
      tasks: tasks ?? this.tasks,
      statusFilter: statusFilter ?? this.statusFilter,
      category: clearCategory ? null : (category ?? this.category),
      sort: sort ?? this.sort,
      searchQuery: searchQuery ?? this.searchQuery,
      visibleLimit: visibleLimit ?? this.visibleLimit,
      isLoading: isLoading ?? this.isLoading,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  int _compare(TaskEntity a, TaskEntity b) {
    return switch (sort) {
      TaskSort.latest => b.createdAt.compareTo(a.createdAt),
      TaskSort.budgetHighToLow => _budgetOf(b).compareTo(_budgetOf(a)),
      TaskSort.budgetLowToHigh => _budgetOf(a).compareTo(_budgetOf(b)),
    };
  }

  double _budgetOf(TaskEntity task) {
    return task.budgetMin > 0 ? task.budgetMin : task.budget;
  }
}
