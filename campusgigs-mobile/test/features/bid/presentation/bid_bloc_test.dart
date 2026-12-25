import 'package:campusgigs_mobile/core/error/failures.dart';
import 'package:campusgigs_mobile/features/bid/application/usecases/submit_bid_usecase.dart';
import 'package:campusgigs_mobile/features/bid/domain/entities/bid_entity.dart';
import 'package:campusgigs_mobile/features/bid/domain/repositories/bid_repository.dart';
import 'package:campusgigs_mobile/features/bid/presentation/bloc/bid_bloc.dart';
import 'package:campusgigs_mobile/features/bid/presentation/bloc/bid_event.dart';
import 'package:campusgigs_mobile/features/bid/presentation/bloc/bid_state.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class _MockBidRepository extends Mock implements BidRepository {}

void main() {
  group('BidBloc', () {
    late _MockBidRepository repository;
    late BidBloc bloc;

    setUp(() {
      repository = _MockBidRepository();
      bloc = BidBloc(
        submitBidUseCase: SubmitBidUseCase(repository),
      );
    });

    tearDown(() => bloc.close());

    test('submitBid_whenSuccessful_thenEmitsSuccess', () async {
      final bid = _bid(status: 'SUBMITTED');
      const params = SubmitBidParams(
        taskId: 'task-1',
        amount: 120,
        estimatedDays: 3,
        proposal: 'I can help',
      );
      when(() => repository.submitBid(params))
          .thenAnswer((_) async => right(bid));

      final states = expectLater(
        bloc.stream,
        emitsInOrder([const BidLoading(), BidSuccess(bid)]),
      );

      bloc.add(const BidSubmitRequested(params));

      await states;
    });

    test('submitBid_whenFailure_thenEmitsFailure', () async {
      const failure = UnauthorizedFailure('Unauthorized');
      const params = SubmitBidParams(
        taskId: 'task-1',
        amount: 120,
        estimatedDays: 3,
        proposal: 'I can help',
      );
      when(() => repository.submitBid(params))
          .thenAnswer((_) async => left(failure));

      final states = expectLater(
        bloc.stream,
        emitsInOrder([const BidLoading(), const BidFailure(failure)]),
      );

      bloc.add(const BidSubmitRequested(params));

      await states;
    });
  });
}

BidEntity _bid({required String status}) {
  return BidEntity(
    id: 'bid-1',
    taskId: 'task-1',
    freelancerId: 'freelancer-1',
    freelancerUsername: 'alex',
    freelancerImageUrl: null,
    freelancerReputation: 4.7,
    amount: 120,
    estimatedDays: 3,
    bidScore: 0.82,
    proposal: 'I can help',
    status: status,
  );
}
