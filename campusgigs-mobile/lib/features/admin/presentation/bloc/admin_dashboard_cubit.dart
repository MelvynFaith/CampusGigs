import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/admin_items.dart';
import '../../domain/entities/admin_section.dart';
import '../../domain/repositories/admin_repository.dart';

final class AdminDashboardCubit extends Cubit<AdminDashboardState> {
  final AdminRepository repository;

  AdminDashboardCubit(this.repository) : super(const AdminDashboardState());

  Future<void> loadOverview() async {
    final current = state.overview;
    emit(
      state.copyWith(
        overview: AdminOverviewData(totals: current.totals, isLoading: true),
      ),
    );
    final result = await repository.getOverview();
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        overview: result.fold(
          (failure) =>
              AdminOverviewData(totals: current.totals, failure: failure),
          (totals) => AdminOverviewData(totals: totals),
        ),
      ),
    );
  }

  /// Loads the next page, or the first one when [refresh] is true.
  Future<void> loadSection(AdminSection section, {bool refresh = false}) async {
    if (section == AdminSection.overview) {
      return loadOverview();
    }
    final current = state.section(section);
    if (!refresh &&
        (current.isLoading || current.isLoadingMore || current.isLastPage)) {
      return;
    }
    final page = refresh ? 0 : current.page + 1;
    final request = Object();
    _setSection(
      section,
      current.copyWith(
        request: request,
        isLoading: refresh,
        isLoadingMore: !refresh,
        clearFailure: true,
      ),
    );

    final result = await repository.getSection(
      section,
      page: page,
      search: current.search,
      filter: current.status,
    );
    if (isClosed) {
      return;
    }
    final latest = state.section(section);
    if (latest.request != request) {
      // The search or filter changed while this answer was on its way.
      return;
    }
    _setSection(
      section,
      result.fold(
        (failure) => latest.copyWith(
          isLoading: false,
          isLoadingMore: false,
          failure: failure,
        ),
        (data) => latest.copyWith(
          items: refresh ? data.items : [...latest.items, ...data.items],
          page: page,
          isLastPage: data.isLast,
          isLoading: false,
          isLoadingMore: false,
        ),
      ),
    );
  }

  void searchChanged(AdminSection section, String search) {
    final current = state.section(section);
    if (current.search == search) {
      return;
    }
    _setSection(
      section,
      AdminSectionData(search: search, status: current.status),
    );
    loadSection(section, refresh: true);
  }

  void filterChanged(AdminSection section, String? status) {
    _setSection(
      section,
      AdminSectionData(search: state.section(section).search, status: status),
    );
    loadSection(section, refresh: true);
  }

  Future<void> deactivateUser(String userId) {
    return _run(repository.deactivateUser(userId), AdminSection.users);
  }

  Future<void> removeTask(String taskId) {
    return _run(repository.removeTask(taskId), AdminSection.tasks);
  }

  Future<void> refundContract(String contractId) {
    return _run(repository.refundContract(contractId), AdminSection.contracts);
  }

  Future<void> resolveReport(String reportId, String status, String adminNote) {
    return _run(
      repository.resolveReport(reportId, status: status, adminNote: adminNote),
      AdminSection.reports,
    );
  }

  void clearMessage() => emit(state.copyWith(clearMessage: true));

  Future<void> _run(
    Future<Either<Failure, Unit>> action,
    AdminSection changedSection,
  ) async {
    final result = await action;
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        message: result.fold(
          (failure) => failure.message,
          (_) => 'Action completed',
        ),
      ),
    );
    if (result.isRight()) {
      await loadSection(changedSection, refresh: true);
    }
  }

  void _setSection(AdminSection section, AdminSectionData data) {
    emit(state.copyWith(sections: {...state.sections, section: data}));
  }
}

final class AdminDashboardState {
  final AdminOverviewData overview;
  final Map<AdminSection, AdminSectionData> sections;
  final String? message;

  const AdminDashboardState({
    this.overview = const AdminOverviewData(),
    this.sections = const {},
    this.message,
  });

  AdminSectionData section(AdminSection section) {
    return sections[section] ?? const AdminSectionData();
  }

  AdminDashboardState copyWith({
    AdminOverviewData? overview,
    Map<AdminSection, AdminSectionData>? sections,
    String? message,
    bool clearMessage = false,
  }) {
    return AdminDashboardState(
      overview: overview ?? this.overview,
      sections: sections ?? this.sections,
      message: clearMessage ? null : (message ?? this.message),
    );
  }
}

final class AdminOverviewData {
  final AdminOverview? totals;
  final bool isLoading;
  final Failure? failure;

  const AdminOverviewData({
    this.totals,
    this.isLoading = false,
    this.failure,
  });
}

final class AdminSectionData {
  final List<Object> items;
  final int page;
  final bool isLoading;
  final bool isLoadingMore;
  final bool isLastPage;
  final String search;
  final String? status;
  final Failure? failure;

  /// Identifies the latest load, so that older answers can be ignored.
  final Object? request;

  const AdminSectionData({
    this.items = const [],
    this.page = 0,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.isLastPage = false,
    this.search = '',
    this.status,
    this.failure,
    this.request,
  });

  bool get isInitialLoading => isLoading && items.isEmpty;

  AdminSectionData copyWith({
    List<Object>? items,
    int? page,
    bool? isLoading,
    bool? isLoadingMore,
    bool? isLastPage,
    Failure? failure,
    bool clearFailure = false,
    Object? request,
  }) {
    return AdminSectionData(
      items: items ?? this.items,
      page: page ?? this.page,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isLastPage: isLastPage ?? this.isLastPage,
      search: search,
      status: status,
      failure: clearFailure ? null : (failure ?? this.failure),
      request: request ?? this.request,
    );
  }
}
