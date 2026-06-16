import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/profile_entity.dart';

sealed class ProfileState extends Equatable {
  const ProfileState();

  @override
  List<Object> get props => [];
}

final class ProfileInitial extends ProfileState {
  const ProfileInitial();
}

final class ProfileLoading extends ProfileState {
  final ProfileState? previous;

  const ProfileLoading({this.previous});

  @override
  List<Object> get props => [if (previous != null) previous!];
}

final class DashboardSuccess extends ProfileState {
  final DashboardEntity dashboard;

  const DashboardSuccess(this.dashboard);

  @override
  List<Object> get props => [dashboard];
}

final class ProfileSuccess extends ProfileState {
  final ProfileEntity profile;

  const ProfileSuccess(this.profile);

  @override
  List<Object> get props => [profile];
}

final class ProfileFailure extends ProfileState {
  final Failure failure;
  final ProfileState? previous;

  const ProfileFailure(this.failure, {this.previous});

  @override
  List<Object> get props => [failure, if (previous != null) previous!];
}

final class ReportSubmitting extends ProfileState {
  final ProfileState? previous;

  const ReportSubmitting({this.previous});

  @override
  List<Object> get props => [if (previous != null) previous!];
}

final class ReportSubmitted extends ProfileState {
  final ProfileState? previous;

  const ReportSubmitted({this.previous});

  @override
  List<Object> get props => [if (previous != null) previous!];
}

final class ReportFailed extends ProfileState {
  final Failure failure;
  final ProfileState? previous;

  const ReportFailed(this.failure, {this.previous});

  @override
  List<Object> get props => [failure, if (previous != null) previous!];
}
