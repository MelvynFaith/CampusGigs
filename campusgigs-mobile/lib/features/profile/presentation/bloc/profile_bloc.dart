import 'package:flutter_bloc/flutter_bloc.dart';

import '../../application/usecases/report_user_usecase.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../domain/repositories/wallet_repository.dart';
import 'profile_event.dart';
import 'profile_state.dart';

final class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final ProfileRepository profileRepository;
  final WalletRepository walletRepository;
  final ReportUserUseCase reportUserUseCase;

  ProfileBloc({
    required this.profileRepository,
    required this.walletRepository,
    required this.reportUserUseCase,
  }) : super(const ProfileInitial()) {
    on<DashboardLoadRequested>(_onDashboardLoadRequested);
    on<ProfileLoadRequested>(_onProfileLoadRequested);
    on<WalletTopUpRequested>(_onWalletTopUpRequested);
    on<WalletWithdrawRequested>(_onWalletWithdrawRequested);
    on<ReviewSubmitRequested>(_onReviewSubmitRequested);
    on<SubmitReportEvent>(_onSubmitReportEvent);
  }

  Future<void> _onDashboardLoadRequested(
    DashboardLoadRequested event,
    Emitter<ProfileState> emit,
  ) async {
    final previous = _contentState;
    emit(ProfileLoading(previous: previous));
    final result = await profileRepository.getDashboard(event.currentUserId);
    result.fold(
      (failure) => emit(ProfileFailure(failure, previous: previous)),
      (dashboard) => emit(DashboardSuccess(dashboard)),
    );
  }

  Future<void> _onProfileLoadRequested(
    ProfileLoadRequested event,
    Emitter<ProfileState> emit,
  ) async {
    final previous = _contentState;
    emit(ProfileLoading(previous: previous));
    final result = await profileRepository.getProfile(event.userId);
    result.fold(
      (failure) => emit(ProfileFailure(failure, previous: previous)),
      (profile) => emit(ProfileSuccess(profile)),
    );
  }

  Future<void> _onWalletTopUpRequested(
    WalletTopUpRequested event,
    Emitter<ProfileState> emit,
  ) async {
    final previous = _contentState;
    emit(ProfileLoading(previous: previous));
    final result = await walletRepository.topUpWallet(event.params);
    await result.fold(
      (failure) async => emit(ProfileFailure(failure, previous: previous)),
      (_) async {
        if (previous is DashboardSuccess) {
          add(DashboardLoadRequested(previous.dashboard.profile.id));
        }
      },
    );
  }

  Future<void> _onWalletWithdrawRequested(
    WalletWithdrawRequested event,
    Emitter<ProfileState> emit,
  ) async {
    final previous = _contentState;
    emit(ProfileLoading(previous: previous));
    final result = await walletRepository.withdrawWallet(event.params);
    await result.fold(
      (failure) async => emit(ProfileFailure(failure, previous: previous)),
      (_) async {
        if (previous is DashboardSuccess) {
          add(DashboardLoadRequested(previous.dashboard.profile.id));
        }
      },
    );
  }

  Future<void> _onReviewSubmitRequested(
    ReviewSubmitRequested event,
    Emitter<ProfileState> emit,
  ) async {
    final previous = _contentState;
    emit(ProfileLoading(previous: previous));
    final result = await profileRepository.submitReview(event.params);
    await result.fold(
      (failure) async => emit(ProfileFailure(failure, previous: previous)),
      (_) async => add(ProfileLoadRequested(event.userId)),
    );
  }

  Future<void> _onSubmitReportEvent(
    SubmitReportEvent event,
    Emitter<ProfileState> emit,
  ) async {
    final previous = _contentState;
    emit(ReportSubmitting(previous: previous));
    final result = await reportUserUseCase(
      reportedUserId: event.reportedUserId,
      category: event.category,
      description: event.description,
    );
    result.fold(
      (failure) => emit(ReportFailed(failure, previous: previous)),
      (_) => emit(ReportSubmitted(previous: previous)),
    );
  }

  ProfileState? get _contentState {
    final currentState = state;
    return switch (currentState) {
      DashboardSuccess() => currentState,
      ProfileSuccess() => currentState,
      ProfileLoading() => currentState.previous,
      ProfileFailure() => currentState.previous,
      ReportSubmitting() => currentState.previous,
      ReportSubmitted() => currentState.previous,
      ReportFailed() => currentState.previous,
      _ => null,
    };
  }
}
