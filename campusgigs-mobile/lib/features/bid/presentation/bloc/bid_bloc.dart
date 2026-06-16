import 'package:flutter_bloc/flutter_bloc.dart';

import '../../application/usecases/shortlist_bid_usecase.dart';
import '../../application/usecases/submit_bid_usecase.dart';
import 'bid_event.dart';
import 'bid_state.dart';

final class BidBloc extends Bloc<BidEvent, BidState> {
  final SubmitBidUseCase submitBidUseCase;
  final ShortlistBidUseCase shortlistBidUseCase;

  BidBloc({
    required this.submitBidUseCase,
    required this.shortlistBidUseCase,
  }) : super(const BidInitial()) {
    on<BidSubmitRequested>(_onSubmitRequested);
    on<BidShortlistRequested>(_onShortlistRequested);
  }

  Future<void> _onSubmitRequested(
    BidSubmitRequested event,
    Emitter<BidState> emit,
  ) async {
    emit(const BidLoading());
    final result = await submitBidUseCase(event.params);
    result.fold(
      (failure) => emit(BidFailure(failure)),
      (bid) => emit(BidSuccess(bid)),
    );
  }

  Future<void> _onShortlistRequested(
    BidShortlistRequested event,
    Emitter<BidState> emit,
  ) async {
    emit(const BidLoading());
    final result = await shortlistBidUseCase(event.bidId);
    result.fold(
      (failure) => emit(BidFailure(failure)),
      (bid) => emit(BidSuccess(bid)),
    );
  }
}
