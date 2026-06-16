import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/wallet_entity.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../datasources/profile_remote_datasource.dart';

final class WalletRepositoryImpl implements WalletRepository {
  final ProfileRemoteDataSource remoteDataSource;

  const WalletRepositoryImpl(this.remoteDataSource);

  @override
  Future<Either<Failure, WalletEntity>> getMyWallet() async {
    try {
      return right(await remoteDataSource.getMyWallet());
    } on DioException catch (error) {
      return left(_failureFrom(error));
    } on Object catch (error) {
      return left(ServerFailure(error.toString(), 'WALLET_LOAD_FAILED'));
    }
  }

  @override
  Future<Either<Failure, WalletEntity>> topUpWallet(
    TopUpWalletParams params,
  ) async {
    try {
      return right(await remoteDataSource.topUpWallet(params));
    } on DioException catch (error) {
      return left(_failureFrom(error));
    } on Object catch (error) {
      return left(ServerFailure(error.toString(), 'WALLET_TOP_UP_FAILED'));
    }
  }

  @override
  Future<Either<Failure, WalletEntity>> withdrawWallet(
    TopUpWalletParams params,
  ) async {
    try {
      return right(await remoteDataSource.withdrawWallet(params));
    } on DioException catch (error) {
      return left(_failureFrom(error));
    } on Object catch (error) {
      return left(ServerFailure(error.toString(), 'WALLET_WITHDRAW_FAILED'));
    }
  }

  Failure _failureFrom(DioException error) {
    final mapped = error.error;
    if (mapped is Failure) {
      return mapped;
    }
    final message = error.message ?? 'Wallet request failed';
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
