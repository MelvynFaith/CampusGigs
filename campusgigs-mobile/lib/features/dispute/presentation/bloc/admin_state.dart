import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/dispute_entity.dart';

sealed class AdminState extends Equatable {
  const AdminState();

  @override
  List<Object> get props => [];
}

final class AdminInitial extends AdminState {
  const AdminInitial();
}

final class AdminLoading extends AdminState {
  final DisputeEntity? previous;

  const AdminLoading({this.previous});

  @override
  List<Object> get props => [if (previous != null) previous!];
}

final class AdminSuccess extends AdminState {
  final DisputeEntity dispute;

  const AdminSuccess(this.dispute);

  @override
  List<Object> get props => [dispute];
}

final class AdminFailure extends AdminState {
  final Failure failure;
  final DisputeEntity? previous;

  const AdminFailure(this.failure, {this.previous});

  @override
  List<Object> get props => [failure, if (previous != null) previous!];
}
