import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/route_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../contract/domain/entities/milestone_entity.dart';
import '../../../shared/widgets/api_error_widget.dart';
import '../../../shared/widgets/escrow_progress_bar.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../domain/entities/contract_entity.dart';
import '../../domain/repositories/contract_repository.dart';
import '../bloc/my_gigs_cubit.dart';

final class MyGigsPage extends StatelessWidget {
  const MyGigsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<MyGigsCubit>(
      create: (_) => MyGigsCubit(GetIt.I<ContractRepository>())..load(),
      child: const _MyGigsView(),
    );
  }
}

final class _MyGigsView extends StatefulWidget {
  const _MyGigsView();

  @override
  State<_MyGigsView> createState() => _MyGigsViewState();
}

final class _MyGigsViewState extends State<_MyGigsView> {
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
      context.read<MyGigsCubit>().showMore();
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      context.read<MyGigsCubit>().search(value);
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    context.read<MyGigsCubit>().search('');
  }

  Future<void> _openFilterSheet(MyGigsState state) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FilterSheet(
        initialStatus: state.statusFilter,
        initialSort: state.sort,
        onApply: (status, sort) => context
            .read<MyGigsCubit>()
            .applyFilters(status: status, sort: sort),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MyGigsCubit, MyGigsState>(
      listener: (context, state) {
        if (state.failure != null && state.contracts.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.failure!.message)),
          );
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('My Gigs'),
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
                onRemoveStatus: () => context.read<MyGigsCubit>().applyFilters(
                      status: GigStatusFilter.all,
                      sort: state.sort,
                    ),
                onRemoveSort: () => context.read<MyGigsCubit>().applyFilters(
                      status: state.statusFilter,
                      sort: GigSort.latest,
                    ),
                onRemoveSearch: _clearSearch,
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  child: _MyGigsBody(
                    key: const ValueKey('my-gigs-list'),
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
                      hintText: 'Search my gigs',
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
  final MyGigsState state;
  final VoidCallback onRemoveStatus;
  final VoidCallback onRemoveSort;
  final VoidCallback onRemoveSearch;

  const _ActiveFilterChips({
    required this.state,
    required this.onRemoveStatus,
    required this.onRemoveSort,
    required this.onRemoveSearch,
  });

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[
      if (state.statusFilter != GigStatusFilter.all)
        _chip(state.statusFilter.label, onRemoveStatus),
      if (state.sort != GigSort.latest) _chip(state.sort.label, onRemoveSort),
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
  final GigStatusFilter initialStatus;
  final GigSort initialSort;
  final void Function(GigStatusFilter status, GigSort sort) onApply;

  const _FilterSheet({
    required this.initialStatus,
    required this.initialSort,
    required this.onApply,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

final class _FilterSheetState extends State<_FilterSheet> {
  late GigStatusFilter _status = widget.initialStatus;
  late GigSort _sort = widget.initialSort;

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
              for (final status in GigStatusFilter.values)
                ChoiceChip(
                  label: Text(status.label),
                  selected: _status == status,
                  onSelected: (_) => setState(() => _status = status),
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
              for (final sort in GigSort.values)
                ChoiceChip(
                  label: Text(sort.label),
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
                    widget.onApply(GigStatusFilter.all, GigSort.latest);
                    Navigator.of(context).pop();
                  },
                  child: const Text('Reset'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    widget.onApply(_status, _sort);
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

final class _MyGigsBody extends StatelessWidget {
  final MyGigsState state;
  final ScrollController scrollController;

  const _MyGigsBody({
    required this.state,
    required this.scrollController,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    if (state.isLoading && state.contracts.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.failure != null && state.contracts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: ApiErrorWidget(
          failure: state.failure!,
          onRetry: context.read<MyGigsCubit>().load,
        ),
      );
    }

    final contracts = state.visibleContracts;
    return RefreshIndicator(
      onRefresh: context.read<MyGigsCubit>().load,
      child: contracts.isEmpty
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
              itemCount: contracts.length + (state.canShowMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= contracts.length) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final contract = contracts[index];
                return _StaggeredListItem(
                  index: index,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _GigCard(
                      contract: contract,
                      onTap: () => context.push(
                        RouteConstants.taskDetail.replaceFirst(
                          ':id',
                          contract.taskId,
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

final class _GigCard extends StatelessWidget {
  final ContractEntity contract;
  final VoidCallback onTap;

  const _GigCard({
    required this.contract,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: r'$');
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                blurRadius: 12,
                color: Colors.black.withValues(alpha: 0.06),
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        contract.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    const SizedBox(width: 12),
                    StatusBadge(status: _statusLabel(contract.status)),
                  ],
                ),
                const SizedBox(height: 14),
                EscrowProgressBar(
                  total: contract.escrowTotal,
                  released: _releasedAmount(contract),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      currency.format(contract.escrowTotal),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const Spacer(),
                    Text(
                      '${contract.remainingRevisions} revisions left',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _statusLabel(ContractStatus status) {
    return switch (status) {
      ContractStatus.active => 'IN_PROGRESS',
      ContractStatus.delivered => 'PENDING_REVIEW',
      ContractStatus.pendingReview => 'PENDING_REVIEW',
      ContractStatus.completed => 'COMPLETED',
      ContractStatus.disputed => 'DISPUTED',
      ContractStatus.autoDisputed => 'AUTO_DISPUTED',
      ContractStatus.refunded => 'REFUNDED',
      ContractStatus.partiallySettled => 'PARTIALLY_SETTLED',
    };
  }

  double _releasedAmount(ContractEntity contract) {
    if (!contract.isMilestoneBased) {
      return contract.escrowReleased;
    }
    final acceptedPercentage = contract.milestones
        .where((m) => m.status == MilestoneStatus.accepted)
        .fold<int>(0, (sum, m) => sum + m.percentage);
    return contract.escrowTotal * acceptedPercentage / 100;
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
        Text('No gigs found', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(
          'Try another search or clear the active filters.',
          style: Theme.of(context).textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
