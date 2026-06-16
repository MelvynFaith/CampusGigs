import 'package:equatable/equatable.dart';

import '../../domain/repositories/bid_repository.dart';

sealed class BidEvent extends Equatable {
  const BidEvent();

  @override
  List<Object> get props => [];
}

final class BidSubmitRequested extends BidEvent {
  final SubmitBidParams params;

  const BidSubmitRequested(this.params);

  @override
  List<Object> get props => [params];
}

final class BidShortlistRequested extends BidEvent {
  final String bidId;

  const BidShortlistRequested(this.bidId);

  @override
  List<Object> get props => [bidId];
}
