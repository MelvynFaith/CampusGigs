import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/dispute_entity.dart';

sealed class DisputeState extends Equatable {
  const DisputeState();

  @override
  List<Object> get props => [];
}

final class DisputeInitial extends DisputeState {
  const DisputeInitial();
}

final class DisputeLoading extends DisputeState {
  final DisputeEntity? previous;

  const DisputeLoading({this.previous});

  @override
  List<Object> get props => [if (previous != null) previous!];
}

final class DisputeSuccess extends DisputeState {
  final DisputeEntity dispute;

  const DisputeSuccess(this.dispute);

  @override
  List<Object> get props => [dispute];
}

final class DisputeFailure extends DisputeState {
  final Failure failure;
  final DisputeEntity? previous;

  const DisputeFailure(this.failure, {this.previous});

  @override
  List<Object> get props => [failure, if (previous != null) previous!];
}
