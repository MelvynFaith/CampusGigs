import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_datasource.dart';
import '../datasources/auth_remote_datasource.dart';

final class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final AuthLocalDataSource localDataSource;

  const AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, AuthSession>> login({
    required String email,
    required String password,
  }) async {
    try {
      final session = await remoteDataSource.login(
        email: email,
        password: password,
      );
      await localDataSource.saveSession(session);
      return right(session);
    } on DioException catch (error) {
      return left(_failureFrom(error));
    }
  }

  @override
  Future<Either<Failure, AuthSession>> register({
    required String username,
    required String email,
    required String password,
    required String fullName,
    required List<String> roles,
  }) async {
    try {
      final session = await remoteDataSource.register(
        username: username,
        email: email,
        password: password,
        fullName: fullName,
        roles: roles,
      );
      await localDataSource.saveSession(session);
      return right(session);
    } on DioException catch (error) {
      return left(_failureFrom(error));
    }
  }

  @override
  Future<UserEntity?> getSavedUser() => localDataSource.getUser();

  @override
  Future<Either<Failure, UserEntity>> refreshUser() async {
    try {
      final user = await remoteDataSource.getCurrentUser();
      await localDataSource.saveUser(user);
      return right(user);
    } on DioException catch (error) {
      return left(_failureFrom(error));
    }
  }

  @override
  Future<void> logout() async {
    final refreshToken = await localDataSource.getRefreshToken();
    await localDataSource.clear();
    if (refreshToken == null) {
      return;
    }
    try {
      await remoteDataSource.logout(refreshToken);
    } on DioException {
      // Best effort: the token expires on its own.
    }
  }

  Failure _failureFrom(DioException error) {
    final mapped = error.error;
    if (mapped is Failure) {
      return mapped;
    }

    final message = error.message ?? 'Authentication request failed';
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
