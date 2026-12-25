import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/bid_entity.dart';
import '../../domain/repositories/bid_repository.dart';
import '../datasources/bid_remote_datasource.dart';

final class BidRepositoryImpl implements BidRepository {
  final BidRemoteDataSource remoteDataSource;

  const BidRepositoryImpl(this.remoteDataSource);

  @override
  Future<Either<Failure, BidEntity>> submitBid(SubmitBidParams params) async {
    try {
      return right(await remoteDataSource.submitBid(params));
    } on DioException catch (error) {
      return left(_failureFrom(error));
    }
  }

  @override
  Future<Either<Failure, BidEntity>> updateBid(
    String bidId,
    SubmitBidParams params,
  ) async {
    try {
      return right(await remoteDataSource.updateBid(bidId, params));
    } on DioException catch (error) {
      return left(_failureFrom(error));
    }
  }

  Failure _failureFrom(DioException error) {
    final mapped = error.error;
    if (mapped is Failure) {
      return mapped;
    }

    final message = error.message ?? 'Bid request failed';
    final statusCode = error.response?.statusCode;
    if (statusCode == null) {
      return NetworkFailure(message);
    }

    return switch (statusCode) {
      400 || 422 => ValidationFailure(message, const {}),
      401 || 403 => UnauthorizedFailure(message),
      404 => NotFoundFailure(message),
      >= 500 => ServerFailure(message, 'SERVER_ERROR'),
      _ => NetworkFailure(message),
    };
  }
}
