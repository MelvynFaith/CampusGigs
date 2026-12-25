import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/route_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../shared/widgets/api_error_widget.dart';
import '../../domain/repositories/task_repository.dart';
import '../bloc/my_tasks_cubit.dart';
import '../widgets/task_card_widget.dart';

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

final class MyTasksPage extends StatelessWidget {
  const MyTasksPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<MyTasksCubit>(
      create: (_) => MyTasksCubit(GetIt.I<TaskRepository>())..load(),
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
      context.read<MyTasksCubit>().showMore();
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      context.read<MyTasksCubit>().search(value);
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    context.read<MyTasksCubit>().search('');
  }

  Future<void> _openFilterSheet(MyTasksState state) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FilterSheet(
        initialStatus: state.statusFilter,
        initialCategory: state.category,
        initialSort: state.sort,
        onApply: (status, category, sort) => context
            .read<MyTasksCubit>()
            .applyFilters(status: status, category: category, sort: sort),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MyTasksCubit, MyTasksState>(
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
                onRemoveStatus: () => context.read<MyTasksCubit>().applyFilters(
                      status: TaskStatusFilter.all,
                      category: state.category,
                      sort: state.sort,
                    ),
                onRemoveCategory: () =>
                    context.read<MyTasksCubit>().applyFilters(
                          status: state.statusFilter,
                          category: null,
                          sort: state.sort,
                        ),
                onRemoveSort: () => context.read<MyTasksCubit>().applyFilters(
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
  final MyTasksState state;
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
      if (state.statusFilter != TaskStatusFilter.all)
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
  final TaskStatusFilter initialStatus;
  final String? initialCategory;
  final TaskSort initialSort;
  final void Function(
    TaskStatusFilter status,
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
  late TaskStatusFilter _status = widget.initialStatus;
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
              for (final status in TaskStatusFilter.values)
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
                      TaskStatusFilter.all,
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
  final MyTasksState state;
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
          onRetry: context.read<MyTasksCubit>().load,
        ),
      );
    }

    final tasks = state.visibleTasks;
    return RefreshIndicator(
      onRefresh: context.read<MyTasksCubit>().load,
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
              itemCount: tasks.length + (state.canShowMore ? 1 : 0),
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
