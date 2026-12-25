import 'package:flutter_bloc/flutter_bloc.dart';

import '../../application/usecases/submit_bid_usecase.dart';
import 'bid_event.dart';
import 'bid_state.dart';

final class BidBloc extends Bloc<BidEvent, BidState> {
  final SubmitBidUseCase submitBidUseCase;

  BidBloc({
    required this.submitBidUseCase,
  }) : super(const BidInitial()) {
    on<BidSubmitRequested>(_onSubmitRequested);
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
}
