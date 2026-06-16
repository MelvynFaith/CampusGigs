import 'package:campusgigs_mobile/core/error/failures.dart';
import 'package:campusgigs_mobile/features/bid/application/usecases/submit_bid_usecase.dart';
import 'package:campusgigs_mobile/features/bid/domain/entities/bid_entity.dart';
import 'package:campusgigs_mobile/features/bid/domain/repositories/bid_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class _MockBidRepository extends Mock implements BidRepository {}

void main() {
  group('SubmitBidUseCase', () {
    late _MockBidRepository repository;
    late SubmitBidUseCase useCase;

    setUp(() {
      repository = _MockBidRepository();
      useCase = SubmitBidUseCase(repository);
    });

    test('call_whenRepositorySucceeds_thenReturnsBid', () async {
      final bid = _bid();
      const params = SubmitBidParams(
        taskId: 'task-1',
        amount: 120,
        estimatedDays: 3,
        proposal: 'I can help',
      );
      when(() => repository.submitBid(params))
          .thenAnswer((_) async => right(bid));

      final result = await useCase(params);

      expect(result, right<Failure, BidEntity>(bid));
    });

    test('call_whenRepositoryFails_thenReturnsFailure', () async {
      const params = SubmitBidParams(
        taskId: 'task-1',
        amount: 120,
        estimatedDays: 3,
        proposal: 'I can help',
      );
      const failure = ValidationFailure('Invalid bid', {});
      when(() => repository.submitBid(params))
          .thenAnswer((_) async => left(failure));

      final result = await useCase(params);

      expect(result, left<Failure, BidEntity>(failure));
    });
  });
}

BidEntity _bid() {
  return const BidEntity(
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
    status: 'SUBMITTED',
  );
}
