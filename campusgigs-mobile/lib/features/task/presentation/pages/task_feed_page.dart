import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/route_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../shared/widgets/api_error_widget.dart';
import '../../domain/repositories/task_repository.dart';
import '../bloc/task_bloc.dart';
import '../bloc/task_event.dart';
import '../bloc/task_state.dart';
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
      TaskSort.budgetHighToLow => 'Budget: High → Low',
      TaskSort.budgetLowToHigh => 'Budget: Low → High',
    };

final class TaskFeedPage extends StatelessWidget {
  const TaskFeedPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TaskBloc>(
      create: (_) => GetIt.I<TaskBloc>()
        ..add(const TaskFeedLoadRequested(forceRefresh: true)),
      child: const _TaskFeedView(),
    );
  }
}

final class _TaskFeedView extends StatefulWidget {
  const _TaskFeedView();

  @override
  State<_TaskFeedView> createState() => _TaskFeedViewState();
}

final class _TaskFeedViewState extends State<_TaskFeedView> {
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
      context.read<TaskBloc>().add(const TaskFeedNextPageRequested());
    }
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      context.read<TaskBloc>().add(TaskSearchChanged(value));
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {});
    context.read<TaskBloc>().add(const TaskSearchChanged(''));
  }

  void _applyCategory(String? category) {
    final state = context.read<TaskBloc>().state;
    final sort = state is TaskFeedSuccess ? state.sort : TaskSort.latest;
    context
        .read<TaskBloc>()
        .add(TaskFilterApplied(category: category, sort: sort));
  }

  Future<void> _openFilterSheet(TaskFeedSuccess state) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FilterSheet(
        initialCategory: state.category,
        initialSort: state.sort,
        onApply: (category, sort) => context
            .read<TaskBloc>()
            .add(TaskFilterApplied(category: category, sort: sort)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _userOf(context);
    final isClient = user?.roles.contains('ROLE_CLIENT') ?? false;

    return Scaffold(
      bottomNavigationBar: AppBottomNav(
        currentIndex: 0,
        fabIcon: isClient ? Icons.add_rounded : Icons.search_rounded,
        onFabTap: () => context.go(
          isClient ? RouteConstants.postTask : RouteConstants.tasks,
        ),
        onTap: (i) => _onNavTap(context, i, user?.id),
      ),
      body: BlocConsumer<TaskBloc, TaskState>(
        listener: (context, state) {
          if (state is TaskFailure) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Tasks could not be loaded.')),
            );
          }
        },
        builder: (context, state) {
          final activeCategory =
              state is TaskFeedSuccess ? state.category : null;
          final isDefault = state is TaskFeedSuccess &&
              state.category == null &&
              state.searchQuery.isEmpty;

          return SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Greeting(
                  name: _firstName(user),
                  onBell: () => context.push(RouteConstants.notifications),
                ),
                _SearchBar(
                  controller: _searchController,
                  hasText: _searchController.text.isNotEmpty,
                  onChanged: _onSearchChanged,
                  onClear: _clearSearch,
                  onFilterTap: state is TaskFeedSuccess
                      ? () => _openFilterSheet(state)
                      : null,
                ),
                const SizedBox(height: 14),
                _CategoryStrip(
                  selected: activeCategory,
                  onSelected: _applyCategory,
                ),
                if (state is TaskFeedSuccess && state.sort != TaskSort.latest)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: AppChip(
                        _sortLabel(state.sort),
                        tiny: true,
                        selected: true,
                      ),
                    ),
                  ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    child: switch (state) {
                      TaskFeedSuccess() => _TaskList(
                          key: const ValueKey('task-list'),
                          state: state,
                          scrollController: _scrollController,
                          showFeatured: isDefault,
                        ),
                      TaskFailure() => Padding(
                          key: const ValueKey('task-error'),
                          padding: const EdgeInsets.all(20),
                          child: ApiErrorWidget(
                            failure: state.failure,
                            onRetry: () => context.read<TaskBloc>().add(
                                  const TaskFeedLoadRequested(
                                      forceRefresh: true),
                                ),
                          ),
                        ),
                      _ => const Center(
                          key: ValueKey('task-loading'),
                          child: CircularProgressIndicator(),
                        ),
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _onNavTap(BuildContext context, int index, String? userId) {
    switch (index) {
      case 0:
        break;
      case 1:
        context.go(RouteConstants.myGigs);
      case 2:
        context.go(RouteConstants.dashboard);
      case 3:
        if (userId != null && userId.isNotEmpty) {
          context.go(RouteConstants.profile.replaceFirst(':id', userId));
        }
    }
  }

  UserEntityLike? _userOf(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    if (authState is AuthAuthenticated) {
      return UserEntityLike(
        id: authState.user.id,
        name: authState.user.fullName.isEmpty
            ? authState.user.username
            : authState.user.fullName,
        roles: authState.user.roles,
      );
    }
    return null;
  }

  String _firstName(UserEntityLike? user) {
    if (user == null || user.name.isEmpty) return 'there';
    return user.name.split(RegExp(r'\s+')).first;
  }
}

/// Minimal view of the authenticated user the feed cares about.
final class UserEntityLike {
  final String id;
  final String name;
  final List<String> roles;
  const UserEntityLike(
      {required this.id, required this.name, required this.roles});
}

final class _Greeting extends StatelessWidget {
  final String name;
  final VoidCallback onBell;

  const _Greeting({required this.name, required this.onBell});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
      child: Row(
        children: [
          CgAvatar(name, size: 42),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back',
                  style: AppTextStyles.sub.copyWith(fontSize: 12.5),
                ),
                Text(
                  '$name 👋',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ),
          _IconCircle(icon: Icons.notifications_none_rounded, onTap: onBell),
        ],
      ),
    );
  }
}

final class _IconCircle extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _IconCircle({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.paper,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.line),
        ),
        child: Icon(icon, size: 21, color: AppColors.text),
      ),
    );
  }
}

final class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final bool hasText;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final VoidCallback? onFilterTap;

  const _SearchBar({
    required this.controller,
    required this.hasText,
    required this.onChanged,
    required this.onClear,
    required this.onFilterTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: AppColors.paper,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.line),
              ),
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                style: AppTextStyles.body,
                decoration: InputDecoration(
                  hintText: 'Search gigs, skills…',
                  filled: false,
                  prefixIcon: const Icon(Icons.search_rounded,
                      size: 20, color: AppColors.text3),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  suffixIcon: hasText
                      ? IconButton(
                          onPressed: onClear,
                          icon: const Icon(Icons.close_rounded, size: 18),
                        )
                      : null,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: onFilterTap,
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: AppColors.ink,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.tune_rounded, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

final class _CategoryStrip extends StatelessWidget {
  final String? selected;
  final ValueChanged<String?> onSelected;

  const _CategoryStrip({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          AppChip('All', selected: selected == null, onTap: () => onSelected(null)),
          for (final c in _categories) ...[
            const SizedBox(width: 9),
            AppChip(c, selected: selected == c, onTap: () => onSelected(c)),
          ],
        ],
      ),
    );
  }
}

final class _TaskList extends StatelessWidget {
  final TaskFeedSuccess state;
  final ScrollController scrollController;
  final bool showFeatured;

  const _TaskList({
    required this.state,
    required this.scrollController,
    required this.showFeatured,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tasks = state.tasks;
    final featured = showFeatured && tasks.isNotEmpty ? tasks.first : null;
    final listTasks = featured == null ? tasks : tasks.skip(1).toList();

    return RefreshIndicator(
      onRefresh: () async {
        context
            .read<TaskBloc>()
            .add(const TaskFeedLoadRequested(forceRefresh: true));
      },
      child: tasks.isEmpty
          ? ListView(
              controller: scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              children: const [SizedBox(height: 80), _EmptyState()],
            )
          : ListView.builder(
              controller: scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              itemCount: listTasks.length +
                  (featured == null ? 0 : 1) +
                  1 + // section header
                  (state.isLoadingMore ? 1 : 0),
              itemBuilder: (context, index) {
                var i = index;
                if (featured != null) {
                  if (i == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 22),
                      child: _FeaturedHero(
                        title: featured.title,
                        budget: featured.budget,
                        onTap: () => context.push('/tasks/${featured.id}'),
                      ),
                    );
                  }
                  i -= 1;
                }
                if (i == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      children: [
                        Text('Open gigs', style: AppTextStyles.h2),
                        const Spacer(),
                        Text(
                          '${tasks.length} shown',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text2,
                          ),
                        ),
                      ],
                    ),
                  );
                }
                i -= 1;
                if (i >= listTasks.length) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final task = listTasks[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 13),
                  child: TaskCardWidget(
                    task: task,
                    onTap: () => context.push('/tasks/${task.id}'),
                  ),
                );
              },
            ),
    );
  }
}

final class _FeaturedHero extends StatelessWidget {
  final String title;
  final num budget;
  final VoidCallback onTap;

  const _FeaturedHero({
    required this.title,
    required this.budget,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return CgTap(
      onTap: onTap,
      child: HeroPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const HeroEyebrow('Featured today', icon: Icons.auto_awesome_rounded),
            const SizedBox(height: 16),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                MoneyText(budget, size: 26, color: AppColors.lime),
                const Spacer(),
                CgButton.lime(
                  label: 'View gig',
                  small: true,
                  expand: false,
                  trailingIcon: Icons.arrow_forward_rounded,
                  onPressed: onTap,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

final class _FilterSheet extends StatefulWidget {
  final String? initialCategory;
  final TaskSort initialSort;
  final void Function(String? category, TaskSort sort) onApply;

  const _FilterSheet({
    required this.initialCategory,
    required this.initialSort,
    required this.onApply,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

final class _FilterSheetState extends State<_FilterSheet> {
  late String? _category = widget.initialCategory;
  late TaskSort _sort = widget.initialSort;

  @override
  Widget build(BuildContext context) {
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
          Text('Filters', style: AppTextStyles.h2),
          const SizedBox(height: 16),
          Text('Category', style: AppTextStyles.cardTitle),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AppChip('All',
                  selected: _category == null,
                  onTap: () => setState(() => _category = null)),
              for (final category in _categories)
                AppChip(category,
                    selected: _category == category,
                    onTap: () => setState(() => _category = category)),
            ],
          ),
          const SizedBox(height: 20),
          Text('Sort', style: AppTextStyles.cardTitle),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final sort in TaskSort.values)
                AppChip(_sortLabel(sort),
                    selected: _sort == sort,
                    onTap: () => setState(() => _sort = sort)),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: CgButton.ghost(
                  label: 'Reset',
                  onPressed: () {
                    widget.onApply(null, TaskSort.latest);
                    Navigator.of(context).pop();
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: CgButton.lime(
                  label: 'Apply',
                  onPressed: () {
                    widget.onApply(_category, _sort);
                    Navigator.of(context).pop();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

final class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.chip,
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Icon(Icons.search_off_rounded,
              color: AppColors.ink, size: 52),
        ),
        const SizedBox(height: 16),
        Text('No gigs found', style: AppTextStyles.h2),
        const SizedBox(height: 8),
        Text(
          'Try another search or clear the active filters.',
          style: AppTextStyles.sub,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
