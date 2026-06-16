import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/route_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../shared/widgets/api_error_widget.dart';
import '../../../shared/widgets/escrow_progress_bar.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../data/models/contract_model.dart';
import '../../domain/entities/contract_entity.dart';
import '../../../contract/domain/entities/milestone_entity.dart';

const int _pageSize = 20;

enum _GigStatusFilter {
  all('All', null),
  inProgress('In Progress', ContractStatus.active),
  pendingReview('Pending Review', ContractStatus.pendingReview),
  completed('Completed', ContractStatus.completed),
  disputed('Disputed', ContractStatus.disputed),
  refunded('Refunded', ContractStatus.refunded),
  settled('Settled', ContractStatus.partiallySettled);

  const _GigStatusFilter(this.label, this.status);

  final String label;
  final ContractStatus? status;

  bool matches(ContractEntity contract) {
    return switch (this) {
      _GigStatusFilter.all => true,
      _GigStatusFilter.inProgress => contract.status == ContractStatus.active,
      _GigStatusFilter.pendingReview =>
        contract.status == ContractStatus.pendingReview ||
            contract.status == ContractStatus.delivered,
      _GigStatusFilter.completed => contract.status == ContractStatus.completed,
      _GigStatusFilter.disputed => contract.status == ContractStatus.disputed ||
          contract.status == ContractStatus.autoDisputed,
      _GigStatusFilter.refunded => contract.status == ContractStatus.refunded,
      _GigStatusFilter.settled =>
        contract.status == ContractStatus.partiallySettled,
    };
  }
}

enum _GigSort {
  latest('Latest'),
  amountHighToLow('Amount: High -> Low'),
  amountLowToHigh('Amount: Low -> High');

  const _GigSort(this.label);

  final String label;
}

final class MyGigsPage extends StatelessWidget {
  const MyGigsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<_MyGigsCubit>(
      create: (_) => _MyGigsCubit(GetIt.I<DioClient>())..loadFirstPage(),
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
      context.read<_MyGigsCubit>().loadNextPage();
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      context.read<_MyGigsCubit>().searchChanged(value);
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    context.read<_MyGigsCubit>().searchChanged('');
  }

  Future<void> _openFilterSheet(_MyGigsState state) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FilterSheet(
        initialStatus: state.statusFilter,
        initialSort: state.sort,
        onApply: (status, sort) => context
            .read<_MyGigsCubit>()
            .filtersApplied(status: status, sort: sort),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<_MyGigsCubit, _MyGigsState>(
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
                onRemoveStatus: () => context
                    .read<_MyGigsCubit>()
                    .statusChanged(_GigStatusFilter.all),
                onRemoveSort: () => context.read<_MyGigsCubit>().filtersApplied(
                      status: state.statusFilter,
                      sort: _GigSort.latest,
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
  final _MyGigsState state;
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
      if (state.statusFilter != _GigStatusFilter.all)
        _chip(state.statusFilter.label, onRemoveStatus),
      if (state.sort != _GigSort.latest) _chip(state.sort.label, onRemoveSort),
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
  final _GigStatusFilter initialStatus;
  final _GigSort initialSort;
  final void Function(_GigStatusFilter status, _GigSort sort) onApply;

  const _FilterSheet({
    required this.initialStatus,
    required this.initialSort,
    required this.onApply,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

final class _FilterSheetState extends State<_FilterSheet> {
  late _GigStatusFilter _status = widget.initialStatus;
  late _GigSort _sort = widget.initialSort;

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
              for (final status in _GigStatusFilter.values)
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
              for (final sort in _GigSort.values)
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
                    widget.onApply(_GigStatusFilter.all, _GigSort.latest);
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
  final _MyGigsState state;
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
          onRetry: context.read<_MyGigsCubit>().loadFirstPage,
        ),
      );
    }

    final contracts = state.visibleContracts;
    return RefreshIndicator(
      onRefresh: () async {
        context.read<_MyGigsCubit>().loadFirstPage();
      },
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
              itemCount: contracts.length + (state.isLoadingMore ? 1 : 0),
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

final class _MyGigsCubit extends Cubit<_MyGigsState> {
  final DioClient dioClient;

  _MyGigsCubit(this.dioClient) : super(const _MyGigsState());

  void loadFirstPage() {
    emit(
      state.copyWith(
        contracts: const [],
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

  void statusChanged(_GigStatusFilter filter) {
    filtersApplied(status: filter, sort: state.sort);
  }

  void filtersApplied({
    required _GigStatusFilter status,
    required _GigSort sort,
  }) {
    if (state.statusFilter == status && state.sort == sort) {
      return;
    }

    if (state.usesLocalPagination) {
      emit(
        state.copyWith(
          statusFilter: status,
          sort: sort,
          visibleLimit: _pageSize,
          failure: _FailurePatch.clear,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        contracts: const [],
        statusFilter: status,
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
        contracts: const [],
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
      '${ApiConstants.me}/contracts',
      queryParameters: {
        'page': page,
        'size': _pageSize,
        if (state.statusFilter.status != null)
          'status': _statusApiValue(state.statusFilter.status!),
        if (state.searchQuery.isNotEmpty) 'search': state.searchQuery,
      },
    ).then<void>((response) {
      if (isClosed) {
        return;
      }

      final pageData = _pageFrom(response.data);
      final nextContracts = replace
          ? pageData.contracts
          : <ContractEntity>[...state.contracts, ...pageData.contracts];
      final nextVisibleLimit = pageData.isPaginated
          ? state.visibleLimit
          : (replace ? _pageSize : state.visibleLimit + _pageSize);

      emit(
        state.copyWith(
          contracts: nextContracts,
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

  _GigPageData _pageFrom(Map<String, dynamic>? body) {
    final data = body?['data'] ?? body;
    if (data is List) {
      final contracts = _contractsFrom(data);
      return _GigPageData(
        contracts: contracts,
        isLast: contracts.length <= _pageSize,
        isPaginated: false,
      );
    }

    if (data is Map) {
      final content = data['content'] ?? data['items'] ?? data['contracts'];
      if (content is List) {
        final contracts = _contractsFrom(content);
        final isPaginated = data.containsKey('last') ||
            data.containsKey('totalPages') ||
            data.containsKey('number');
        return _GigPageData(
          contracts: contracts,
          isLast: isPaginated ? _isLastPage(data, contracts.length) : true,
          isPaginated: isPaginated,
        );
      }
    }

    return const _GigPageData(
      contracts: [],
      isLast: true,
      isPaginated: false,
    );
  }

  List<ContractEntity> _contractsFrom(List<dynamic> data) {
    return data
        .whereType<Map>()
        .map((item) => ContractModel.fromJson(Map<String, dynamic>.from(item)))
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

  String _statusApiValue(ContractStatus status) {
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

  Failure _failureFrom(Object error) {
    if (error is DioException) {
      final mapped = error.error;
      if (mapped is Failure) {
        return mapped;
      }
      final message = error.message ?? 'Unable to load your gigs';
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
    return NetworkFailure('Unable to load your gigs');
  }
}

final class _MyGigsState {
  final List<ContractEntity> contracts;
  final _GigStatusFilter statusFilter;
  final _GigSort sort;
  final String searchQuery;
  final int page;
  final int visibleLimit;
  final bool usesLocalPagination;
  final bool isLastPage;
  final bool isLoading;
  final bool isLoadingMore;
  final Failure? failure;

  const _MyGigsState({
    this.contracts = const [],
    this.statusFilter = _GigStatusFilter.all,
    this.sort = _GigSort.latest,
    this.searchQuery = '',
    this.page = 0,
    this.visibleLimit = _pageSize,
    this.usesLocalPagination = false,
    this.isLastPage = false,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.failure,
  });

  List<ContractEntity> get filteredContracts {
    final query = searchQuery.toLowerCase();
    final filtered = contracts.where((contract) {
      final matchesStatus = statusFilter.matches(contract);
      final matchesSearch =
          query.isEmpty || contract.title.toLowerCase().contains(query);
      return matchesStatus && matchesSearch;
    }).toList(growable: false);
    filtered.sort(_compareContracts);
    return filtered;
  }

  List<ContractEntity> get visibleContracts {
    final filtered = filteredContracts;
    if (!usesLocalPagination) {
      return filtered;
    }
    return filtered.take(visibleLimit).toList(growable: false);
  }

  bool get canLoadMore {
    if (usesLocalPagination) {
      return visibleContracts.length < filteredContracts.length;
    }
    return !isLastPage;
  }

  _MyGigsState copyWith({
    List<ContractEntity>? contracts,
    _GigStatusFilter? statusFilter,
    _GigSort? sort,
    String? searchQuery,
    int? page,
    int? visibleLimit,
    bool? usesLocalPagination,
    bool? isLastPage,
    bool? isLoading,
    bool? isLoadingMore,
    Object? failure = _FailurePatch.keep,
  }) {
    return _MyGigsState(
      contracts: contracts ?? this.contracts,
      statusFilter: statusFilter ?? this.statusFilter,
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

  int _compareContracts(ContractEntity a, ContractEntity b) {
    return switch (sort) {
      _GigSort.latest => _dateOf(b).compareTo(_dateOf(a)),
      _GigSort.amountHighToLow => b.escrowTotal.compareTo(a.escrowTotal),
      _GigSort.amountLowToHigh => a.escrowTotal.compareTo(b.escrowTotal),
    };
  }

  DateTime _dateOf(ContractEntity contract) {
    return contract.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
  }
}

final class _GigPageData {
  final List<ContractEntity> contracts;
  final bool isLast;
  final bool isPaginated;

  const _GigPageData({
    required this.contracts,
    required this.isLast,
    required this.isPaginated,
  });
}

enum _FailurePatch {
  keep,
  clear;

  static Failure set(Failure failure) => failure;
}
