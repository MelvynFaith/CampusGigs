import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/contract_entity.dart';
import '../../domain/repositories/contract_repository.dart';

enum GigStatusFilter {
  all('All'),
  inProgress('In Progress'),
  pendingReview('Pending Review'),
  completed('Completed'),
  disputed('Disputed'),
  refunded('Refunded'),
  settled('Settled');

  const GigStatusFilter(this.label);

  final String label;

  bool matches(ContractEntity contract) {
    return switch (this) {
      GigStatusFilter.all => true,
      GigStatusFilter.inProgress => contract.status == ContractStatus.active,
      GigStatusFilter.pendingReview =>
        contract.status == ContractStatus.pendingReview ||
            contract.status == ContractStatus.delivered,
      GigStatusFilter.completed => contract.status == ContractStatus.completed,
      GigStatusFilter.disputed => contract.status == ContractStatus.disputed ||
          contract.status == ContractStatus.autoDisputed,
      GigStatusFilter.refunded => contract.status == ContractStatus.refunded,
      GigStatusFilter.settled =>
        contract.status == ContractStatus.partiallySettled,
    };
  }
}

enum GigSort {
  latest('Latest'),
  amountHighToLow('Amount: High -> Low'),
  amountLowToHigh('Amount: Low -> High');

  const GigSort(this.label);

  final String label;
}

/// Loads the whole list once. Search, filters, sorting and paging are local.
final class MyGigsCubit extends Cubit<MyGigsState> {
  static const int pageSize = 20;

  final ContractRepository repository;

  MyGigsCubit(this.repository) : super(const MyGigsState());

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, clearFailure: true));
    final result = await repository.getMyContracts();
    if (isClosed) {
      return;
    }
    emit(
      result.fold(
        (failure) => state.copyWith(isLoading: false, failure: failure),
        (contracts) => state.copyWith(isLoading: false, contracts: contracts),
      ),
    );
  }

  void showMore() {
    if (state.canShowMore) {
      emit(state.copyWith(visibleLimit: state.visibleLimit + pageSize));
    }
  }

  void applyFilters({
    required GigStatusFilter status,
    required GigSort sort,
  }) {
    emit(
      state.copyWith(
        statusFilter: status,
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

final class MyGigsState {
  final List<ContractEntity> contracts;
  final GigStatusFilter statusFilter;
  final GigSort sort;
  final String searchQuery;
  final int visibleLimit;
  final bool isLoading;
  final Failure? failure;

  const MyGigsState({
    this.contracts = const [],
    this.statusFilter = GigStatusFilter.all,
    this.sort = GigSort.latest,
    this.searchQuery = '',
    this.visibleLimit = MyGigsCubit.pageSize,
    this.isLoading = false,
    this.failure,
  });

  List<ContractEntity> get _matching {
    final query = searchQuery.toLowerCase();
    return contracts
        .where((item) =>
            statusFilter.matches(item) &&
            item.title.toLowerCase().contains(query))
        .toList(growable: false)
      ..sort(_compare);
  }

  List<ContractEntity> get visibleContracts {
    return _matching.take(visibleLimit).toList(growable: false);
  }

  bool get canShowMore => _matching.length > visibleLimit;

  MyGigsState copyWith({
    List<ContractEntity>? contracts,
    GigStatusFilter? statusFilter,
    GigSort? sort,
    String? searchQuery,
    int? visibleLimit,
    bool? isLoading,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return MyGigsState(
      contracts: contracts ?? this.contracts,
      statusFilter: statusFilter ?? this.statusFilter,
      sort: sort ?? this.sort,
      searchQuery: searchQuery ?? this.searchQuery,
      visibleLimit: visibleLimit ?? this.visibleLimit,
      isLoading: isLoading ?? this.isLoading,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  int _compare(ContractEntity a, ContractEntity b) {
    return switch (sort) {
      GigSort.latest => _dateOf(b).compareTo(_dateOf(a)),
      GigSort.amountHighToLow => b.escrowTotal.compareTo(a.escrowTotal),
      GigSort.amountLowToHigh => a.escrowTotal.compareTo(b.escrowTotal),
    };
  }

  DateTime _dateOf(ContractEntity contract) {
    return contract.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
  }
}
