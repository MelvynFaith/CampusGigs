import 'package:equatable/equatable.dart';

import '../../domain/repositories/profile_repository.dart';
import '../../domain/repositories/wallet_repository.dart';

sealed class ProfileEvent extends Equatable {
  const ProfileEvent();

  @override
  List<Object> get props => [];
}

final class DashboardLoadRequested extends ProfileEvent {
  final String currentUserId;

  const DashboardLoadRequested(this.currentUserId);

  @override
  List<Object> get props => [currentUserId];
}

final class ProfileLoadRequested extends ProfileEvent {
  final String userId;

  const ProfileLoadRequested(this.userId);

  @override
  List<Object> get props => [userId];
}

final class WalletTopUpRequested extends ProfileEvent {
  final TopUpWalletParams params;

  const WalletTopUpRequested(this.params);

  @override
  List<Object> get props => [params];
}

final class ReviewSubmitRequested extends ProfileEvent {
  final SubmitReviewParams params;
  final String userId;

  const ReviewSubmitRequested({
    required this.params,
    required this.userId,
  });

  @override
  List<Object> get props => [params, userId];
}

final class SubmitReportEvent extends ProfileEvent {
  final String reportedUserId;
  final String category;
  final String? description;

  const SubmitReportEvent(
    this.reportedUserId,
    this.category,
    this.description,
  );

  @override
  List<Object> get props => [
        reportedUserId,
        category,
        description ?? '',
      ];
}

final class WalletWithdrawRequested extends ProfileEvent {
  final TopUpWalletParams params;

  const WalletWithdrawRequested(this.params);

  @override
  List<Object> get props => [params];
}
