import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';

final class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;

  const AuthRepositoryImpl(this.remoteDataSource);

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
      return right(session);
    } on DioException catch (error) {
      return left(_failureFrom(error));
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
