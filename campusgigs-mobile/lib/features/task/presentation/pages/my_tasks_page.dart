import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/route_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../shared/widgets/api_error_widget.dart';
import '../../data/models/task_model.dart';
import '../../domain/entities/task_entity.dart';
import '../../domain/repositories/task_repository.dart';
import '../widgets/task_card_widget.dart';

const int _pageSize = 20;

const List<String> _categories = [
  'Design',
  'Programming',
  'Writing',
  'Video',
  'Music',
  'Marketing',
  'Translation',
  'Other',
];

String _sortLabel(TaskSort sort) => switch (sort) {
      TaskSort.latest => 'Latest',
      TaskSort.budgetHighToLow => 'Budget: High -> Low',
      TaskSort.budgetLowToHigh => 'Budget: Low -> High',
    };

enum _TaskStatusFilter {
  all('All', null),
  open('Open', 'OPEN'),
  inProgress('In Progress', 'IN_PROGRESS'),
  completed('Completed', 'COMPLETED'),
  cancelled('Cancelled', 'CANCELLED');

  const _TaskStatusFilter(this.label, this.apiValue);

  final String label;
  final String? apiValue;

  bool matches(TaskEntity task) {
    return switch (this) {
      _TaskStatusFilter.all => true,
      _TaskStatusFilter.open => task.status == TaskStatus.open,
      _TaskStatusFilter.inProgress => task.status == TaskStatus.inProgress,
      _TaskStatusFilter.completed => task.status == TaskStatus.completed,
      _TaskStatusFilter.cancelled => task.status == TaskStatus.cancelled,
    };
  }
}

final class MyTasksPage extends StatelessWidget {
  const MyTasksPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<_MyTasksCubit>(
      create: (_) => _MyTasksCubit(GetIt.I<DioClient>())..loadFirstPage(),
      child: const _MyTasksView(),
    );
  }
}

final class _MyTasksView extends StatefulWidget {
  const _MyTasksView();

  @override
  State<_MyTasksView> createState() => _MyTasksViewState();
}

final class _MyTasksViewState extends State<_MyTasksView> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) {
      return;
    }
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 240) {
      context.read<_MyTasksCubit>().loadNextPage();
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      context.read<_MyTasksCubit>().searchChanged(value);
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    context.read<_MyTasksCubit>().searchChanged('');
  }

  Future<void> _openFilterSheet(_MyTasksState state) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FilterSheet(
        initialStatus: state.statusFilter,
        initialCategory: state.category,
        initialSort: state.sort,
        onApply: (status, category, sort) => context
            .read<_MyTasksCubit>()
            .filtersApplied(status: status, category: category, sort: sort),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<_MyTasksCubit, _MyTasksState>(
      listener: (context, state) {
        if (state.failure != null && state.tasks.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.failure!.message)),
          );
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('My Tasks'),
            leading: IconButton(
              onPressed: () => context.go(RouteConstants.dashboard),
              icon: const Icon(Icons.arrow_back),
            ),
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SearchBar(
                controller: _searchController,
                onChanged: _onSearchChanged,
                onClear: _clearSearch,
                onFilterTap: () => _openFilterSheet(state),
              ),
              _ActiveFilterChips(
                state: state,
                onRemoveStatus: () => context
                    .read<_MyTasksCubit>()
                    .statusChanged(_TaskStatusFilter.all),
                onRemoveCategory: () =>
                    context.read<_MyTasksCubit>().filtersApplied(
                          status: state.statusFilter,
                          category: null,
                          sort: state.sort,
                        ),
                onRemoveSort: () =>
                    context.read<_MyTasksCubit>().filtersApplied(
                          status: state.statusFilter,
                          category: state.category,
                          sort: TaskSort.latest,
                        ),
                onRemoveSearch: _clearSearch,
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  child: _MyTasksBody(
                    key: const ValueKey('my-task-list'),
                    state: state,
                    scrollController: _scrollController,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

final class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final VoidCallback onFilterTap;

  const _SearchBar({
    required this.controller,
    required this.onChanged,
    required this.onClear,
    required this.onFilterTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.paper,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.line),
              ),
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, value, child) {
                  return TextField(
                    controller: controller,
                    onChanged: onChanged,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search my tasks',
                      filled: false,
                      prefixIcon: const Icon(Icons.search_rounded,
                          size: 20, color: AppColors.text3),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 14,
                      ),
                      suffixIcon: value.text.isEmpty
                          ? null
                          : IconButton(
                              onPressed: onClear,
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: 12),
          Material(
            color: AppColors.ink,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onFilterTap,
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Icon(Icons.tune_rounded, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final class _ActiveFilterChips extends StatelessWidget {
  final _MyTasksState state;
  final VoidCallback onRemoveStatus;
  final VoidCallback onRemoveCategory;
  final VoidCallback onRemoveSort;
  final VoidCallback onRemoveSearch;

  const _ActiveFilterChips({
    required this.state,
    required this.onRemoveStatus,
    required this.onRemoveCategory,
    required this.onRemoveSort,
    required this.onRemoveSearch,
  });

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[
      if (state.statusFilter != _TaskStatusFilter.all)
        _chip(state.statusFilter.label, onRemoveStatus),
      if (state.category != null) _chip(state.category!, onRemoveCategory),
      if (state.sort != TaskSort.latest)
        _chip(_sortLabel(state.sort), onRemoveSort),
      if (state.searchQuery.isNotEmpty)
        _chip('"${state.searchQuery}"', onRemoveSearch),
    ];
    if (chips.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Wrap(spacing: 8, runSpacing: 8, children: chips),
    );
  }

  Widget _chip(String label, VoidCallback onRemove) {
    return InputChip(label: Text(label), onDeleted: onRemove);
  }
}

final class _FilterSheet extends StatefulWidget {
  final _TaskStatusFilter initialStatus;
  final String? initialCategory;
  final TaskSort initialSort;
  final void Function(
    _TaskStatusFilter status,
    String? category,
    TaskSort sort,
  ) onApply;

  const _FilterSheet({
    required this.initialStatus,
    required this.initialCategory,
    required this.initialSort,
    required this.onApply,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

final class _FilterSheetState extends State<_FilterSheet> {
  late _TaskStatusFilter _status = widget.initialStatus;
  late String? _category = widget.initialCategory;
  late TaskSort _sort = widget.initialSort;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Filters', style: textTheme.titleLarge),
          const SizedBox(height: 16),
          Text('Status', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final status in _TaskStatusFilter.values)
                ChoiceChip(
                  label: Text(status.label),
                  selected: _status == status,
                  onSelected: (_) => setState(() => _status = status),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text('Category', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _category == null,
                onSelected: (_) => setState(() => _category = null),
              ),
              for (final category in _categories)
                ChoiceChip(
                  label: Text(category),
                  selected: _category == category,
                  onSelected: (_) => setState(() => _category = category),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text('Sort', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final sort in TaskSort.values)
                ChoiceChip(
                  label: Text(_sortLabel(sort)),
                  selected: _sort == sort,
                  onSelected: (_) => setState(() => _sort = sort),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    widget.onApply(
                      _TaskStatusFilter.all,
                      null,
                      TaskSort.latest,
                    );
                    Navigator.of(context).pop();
                  },
                  child: const Text('Reset'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    widget.onApply(_status, _category, _sort);
                    Navigator.of(context).pop();
                  },
                  child: const Text('Apply'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

final class _MyTasksBody extends StatelessWidget {
  final _MyTasksState state;
  final ScrollController scrollController;

  const _MyTasksBody({
    required this.state,
    required this.scrollController,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    if (state.isLoading && state.tasks.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.failure != null && state.tasks.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: ApiErrorWidget(
          failure: state.failure!,
          onRetry: context.read<_MyTasksCubit>().loadFirstPage,
        ),
      );
    }

    final tasks = state.visibleTasks;
    return RefreshIndicator(
      onRefresh: () async {
        context.read<_MyTasksCubit>().loadFirstPage();
      },
      child: tasks.isEmpty
          ? ListView(
              controller: scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: const [SizedBox(height: 80), _EmptyState()],
            )
          : ListView.builder(
              controller: scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              itemCount: tasks.length + (state.isLoadingMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= tasks.length) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final task = tasks[index];
                return _StaggeredListItem(
                  index: index,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TaskCardWidget(
                      task: task,
                      onTap: () => context.go(
                        RouteConstants.taskDetail.replaceFirst(
                          ':id',
                          task.id,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

final class _StaggeredListItem extends StatelessWidget {
  final int index;
  final Widget child;

  const _StaggeredListItem({
    required this.index,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final delay = (index * 45).clamp(0, 360);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 260 + delay),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 18 * (1 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

final class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.lightBlueTint,
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Padding(
            padding: EdgeInsets.all(24),
            child: Icon(
              Icons.assignment_outlined,
              color: AppColors.primary,
              size: 52,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('No tasks found', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(
          'Try another status or search by a different title.',
          style: Theme.of(context).textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

final class _MyTasksCubit extends Cubit<_MyTasksState> {
  final DioClient dioClient;

  _MyTasksCubit(this.dioClient) : super(const _MyTasksState());

  void loadFirstPage() {
    emit(
      state.copyWith(
        tasks: const [],
        page: 0,
        visibleLimit: _pageSize,
        isLastPage: false,
        isLoading: true,
        isLoadingMore: false,
        failure: _FailurePatch.clear,
      ),
    );
    _loadPage(0, replace: true);
  }

  void loadNextPage() {
    if (state.isLoading || state.isLoadingMore || !state.canLoadMore) {
      return;
    }

    if (state.usesLocalPagination) {
      emit(state.copyWith(visibleLimit: state.visibleLimit + _pageSize));
      return;
    }

    emit(state.copyWith(isLoadingMore: true, failure: _FailurePatch.clear));
    _loadPage(state.page + 1, replace: false);
  }

  void statusChanged(_TaskStatusFilter filter) {
    filtersApplied(status: filter, category: state.category, sort: state.sort);
  }

  void filtersApplied({
    required _TaskStatusFilter status,
    required String? category,
    required TaskSort sort,
  }) {
    if (state.statusFilter == status &&
        state.category == category &&
        state.sort == sort) {
      return;
    }

    if (state.usesLocalPagination) {
      emit(
        state.copyWith(
          statusFilter: status,
          category: category,
          clearCategory: category == null,
          sort: sort,
          visibleLimit: _pageSize,
          failure: _FailurePatch.clear,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        tasks: const [],
        statusFilter: status,
        category: category,
        clearCategory: category == null,
        sort: sort,
        page: 0,
        visibleLimit: _pageSize,
        isLastPage: false,
        isLoading: true,
        failure: _FailurePatch.clear,
      ),
    );
    _loadPage(0, replace: true);
  }

  void searchChanged(String query) {
    final trimmed = query.trim();
    if (state.searchQuery == trimmed) {
      return;
    }

    if (state.usesLocalPagination) {
      emit(
        state.copyWith(
          searchQuery: trimmed,
          visibleLimit: _pageSize,
          failure: _FailurePatch.clear,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        tasks: const [],
        searchQuery: trimmed,
        page: 0,
        visibleLimit: _pageSize,
        isLastPage: false,
        isLoading: true,
        failure: _FailurePatch.clear,
      ),
    );
    _loadPage(0, replace: true);
  }

  void _loadPage(int page, {required bool replace}) {
    dioClient.get<Map<String, dynamic>>(
      '${ApiConstants.me}/tasks',
      queryParameters: {
        'page': page,
        'size': _pageSize,
        if (state.statusFilter.apiValue != null)
          'status': state.statusFilter.apiValue,
        if (state.category != null && state.category!.isNotEmpty)
          'category': state.category,
        'sort': state.sort.apiValue,
        if (state.searchQuery.isNotEmpty) 'search': state.searchQuery,
      },
    ).then<void>((response) {
      if (isClosed) {
        return;
      }

      final pageData = _pageFrom(response.data, page);
      final nextTasks = replace
          ? pageData.tasks
          : <TaskEntity>[...state.tasks, ...pageData.tasks];
      final nextVisibleLimit = pageData.isPaginated
          ? state.visibleLimit
          : (replace ? _pageSize : state.visibleLimit + _pageSize);

      emit(
        state.copyWith(
          tasks: nextTasks,
          page: page,
          visibleLimit: nextVisibleLimit,
          usesLocalPagination: !pageData.isPaginated,
          isLastPage: pageData.isLast,
          isLoading: false,
          isLoadingMore: false,
          failure: _FailurePatch.clear,
        ),
      );
    }).onError<Object>((error, stackTrace) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isLoading: false,
            isLoadingMore: false,
            failure: _FailurePatch.set(_failureFrom(error)),
          ),
        );
      }
    });
  }

  _TaskPageData _pageFrom(Map<String, dynamic>? body, int page) {
    final data = body?['data'] ?? body;
    if (data is List) {
      final tasks = _tasksFrom(data);
      return _TaskPageData(
        tasks: tasks,
        isLast: tasks.length <= _pageSize,
        isPaginated: false,
      );
    }

    if (data is Map) {
      final content = data['content'] ?? data['items'] ?? data['tasks'];
      if (content is List) {
        final tasks = _tasksFrom(content);
        final isPaginated = data.containsKey('last') ||
            data.containsKey('totalPages') ||
            data.containsKey('number');

        return _TaskPageData(
          tasks: tasks,
          isLast: isPaginated ? _isLastPage(data, tasks.length) : true,
          isPaginated: isPaginated,
        );
      }
    }

    return const _TaskPageData(
      tasks: [],
      isLast: true,
      isPaginated: false,
    );
  }

  List<TaskEntity> _tasksFrom(List<dynamic> data) {
    return data
        .whereType<Map>()
        .map((item) => TaskModel.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  bool _isLastPage(Map<dynamic, dynamic> data, int received) {
    final last = data['last'];
    if (last is bool) {
      return last;
    }

    final totalPages = data['totalPages'];
    final number = data['number'];
    if (totalPages is num && number is num) {
      return number + 1 >= totalPages;
    }

    return received < _pageSize;
  }

  Failure _failureFrom(Object error) {
    if (error is DioException) {
      final mapped = error.error;
      if (mapped is Failure) {
        return mapped;
      }

      final message = error.message ?? 'Unable to load your tasks';
      final statusCode = error.response?.statusCode;
      if (statusCode == 401 || statusCode == 403) {
        return UnauthorizedFailure(message);
      }
      if (statusCode == 404) {
        return NotFoundFailure(message);
      }
      if (statusCode != null && statusCode >= 500) {
        return ServerFailure(message, 'SERVER_ERROR');
      }
      return NetworkFailure(message);
    }
    return NetworkFailure('Unable to load your tasks');
  }
}

final class _MyTasksState {
  final List<TaskEntity> tasks;
  final _TaskStatusFilter statusFilter;
  final String? category;
  final TaskSort sort;
  final String searchQuery;
  final int page;
  final int visibleLimit;
  final bool usesLocalPagination;
  final bool isLastPage;
  final bool isLoading;
  final bool isLoadingMore;
  final Failure? failure;

  const _MyTasksState({
    this.tasks = const [],
    this.statusFilter = _TaskStatusFilter.all,
    this.category,
    this.sort = TaskSort.latest,
    this.searchQuery = '',
    this.page = 0,
    this.visibleLimit = _pageSize,
    this.usesLocalPagination = false,
    this.isLastPage = false,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.failure,
  });

  List<TaskEntity> get filteredTasks {
    final query = searchQuery.toLowerCase();
    final filtered = tasks.where((task) {
      final matchesStatus = statusFilter.matches(task);
      final matchesCategory = category == null || task.category == category;
      final matchesSearch =
          query.isEmpty || task.title.toLowerCase().contains(query);
      return matchesStatus && matchesCategory && matchesSearch;
    }).toList(growable: false);
    filtered.sort(_compareTasks);
    return filtered;
  }

  List<TaskEntity> get visibleTasks {
    final filtered = filteredTasks;
    if (!usesLocalPagination) {
      return filtered;
    }
    return filtered.take(visibleLimit).toList(growable: false);
  }

  bool get canLoadMore {
    if (usesLocalPagination) {
      return visibleTasks.length < filteredTasks.length;
    }
    return !isLastPage;
  }

  _MyTasksState copyWith({
    List<TaskEntity>? tasks,
    _TaskStatusFilter? statusFilter,
    String? category,
    bool clearCategory = false,
    TaskSort? sort,
    String? searchQuery,
    int? page,
    int? visibleLimit,
    bool? usesLocalPagination,
    bool? isLastPage,
    bool? isLoading,
    bool? isLoadingMore,
    Object? failure = _FailurePatch.keep,
  }) {
    return _MyTasksState(
      tasks: tasks ?? this.tasks,
      statusFilter: statusFilter ?? this.statusFilter,
      category: clearCategory ? null : (category ?? this.category),
      sort: sort ?? this.sort,
      searchQuery: searchQuery ?? this.searchQuery,
      page: page ?? this.page,
      visibleLimit: visibleLimit ?? this.visibleLimit,
      usesLocalPagination: usesLocalPagination ?? this.usesLocalPagination,
      isLastPage: isLastPage ?? this.isLastPage,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      failure: _nextFailure(failure),
    );
  }

  Failure? _nextFailure(Object? failure) {
    if (failure == _FailurePatch.keep) {
      return this.failure;
    }
    if (failure == _FailurePatch.clear) {
      return null;
    }
    if (failure is Failure) {
      return failure;
    }
    return this.failure;
  }

  int _compareTasks(TaskEntity a, TaskEntity b) {
    return switch (sort) {
      TaskSort.latest => b.createdAt.compareTo(a.createdAt),
      TaskSort.budgetHighToLow => _sortBudget(b).compareTo(_sortBudget(a)),
      TaskSort.budgetLowToHigh => _sortBudget(a).compareTo(_sortBudget(b)),
    };
  }

  double _sortBudget(TaskEntity task) {
    if (task.budgetMin > 0) {
      return task.budgetMin;
    }
    return task.budget;
  }
}

final class _TaskPageData {
  final List<TaskEntity> tasks;
  final bool isLast;
  final bool isPaginated;

  const _TaskPageData({
    required this.tasks,
    required this.isLast,
    required this.isPaginated,
  });
}

enum _FailurePatch {
  keep,
  clear;

  static Failure set(Failure failure) => failure;
}
