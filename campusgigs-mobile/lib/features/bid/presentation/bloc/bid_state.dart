import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/bid_entity.dart';

sealed class BidState extends Equatable {
  const BidState();

  @override
  List<Object> get props => [];
}

final class BidInitial extends BidState {
  const BidInitial();
}

final class BidLoading extends BidState {
  const BidLoading();
}

final class BidSuccess extends BidState {
  final BidEntity bid;

  const BidSuccess(this.bid);

  @override
  List<Object> get props => [bid];
}

final class BidFailure extends BidState {
  final Failure failure;

  const BidFailure(this.failure);

  @override
  List<Object> get props => [failure];
}
