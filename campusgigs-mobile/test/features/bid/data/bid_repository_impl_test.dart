import 'package:campusgigs_mobile/core/error/failures.dart';
import 'package:campusgigs_mobile/features/bid/data/datasources/bid_remote_datasource.dart';
import 'package:campusgigs_mobile/features/bid/data/models/bid_model.dart';
import 'package:campusgigs_mobile/features/bid/data/repositories/bid_repository_impl.dart';
import 'package:campusgigs_mobile/features/bid/domain/entities/bid_entity.dart';
import 'package:campusgigs_mobile/features/bid/domain/repositories/bid_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class _MockBidRemoteDataSource extends Mock
    implements BidRemoteDataSource {}

void main() {
  group('BidRepositoryImpl', () {
    late _MockBidRemoteDataSource remoteDataSource;
    late BidRepositoryImpl repository;

    setUp(() {
      remoteDataSource = _MockBidRemoteDataSource();
      repository = BidRepositoryImpl(remoteDataSource);
    });

    test('submitBid_whenRemoteSucceeds_thenReturnsBid', () async {
      final bid = _bidModel(status: 'SUBMITTED');
      const params = SubmitBidParams(
        taskId: 'task-1',
        amount: 120,
        estimatedDays: 3,
        proposal: 'I can help',
      );
      when(() => remoteDataSource.submitBid(params))
          .thenAnswer((_) async => bid);

      final result = await repository.submitBid(params);

      expect(result, right<Failure, BidEntity>(bid));
    });

    test('submitBid_whenDioHasMappedFailure_thenReturnsFailure', () async {
      const failure = UnauthorizedFailure('Unauthorized');
      const params = SubmitBidParams(
        taskId: 'task-1',
        amount: 120,
        estimatedDays: 3,
        proposal: 'I can help',
      );
      when(() => remoteDataSource.submitBid(params)).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/tasks/task-1/bids'),
          error: failure,
        ),
      );

      final result = await repository.submitBid(params);

      expect(result, left<Failure, BidEntity>(failure));
    });
  });
}

BidModel _bidModel({required String status}) {
  return BidModel(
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
