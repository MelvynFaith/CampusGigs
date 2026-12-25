import 'package:campusgigs_mobile/core/error/failures.dart';
import 'package:campusgigs_mobile/core/network/session_tokens.dart';
import 'package:campusgigs_mobile/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:campusgigs_mobile/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:campusgigs_mobile/features/auth/data/models/user_model.dart';
import 'package:campusgigs_mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:campusgigs_mobile/features/auth/domain/entities/user_entity.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../core/network/fakes.dart';

final class _MockAuthRemoteDataSource extends Mock
    implements AuthRemoteDataSource {}

void main() {
  group('AuthRepositoryImpl', () {
    late _MockAuthRemoteDataSource remoteDataSource;
    late FakeSecureStorage storage;
    late bool cachesCleared;
    late AuthLocalDataSource localDataSource;
    late AuthRepositoryImpl repository;

    setUp(() {
      storage = FakeSecureStorage();
      cachesCleared = false;
      remoteDataSource = _MockAuthRemoteDataSource();
      localDataSource = AuthLocalDataSourceImpl(
        tokens: SessionTokens(storage: storage),
        clearCaches: () async => cachesCleared = true,
      );
      repository = AuthRepositoryImpl(
        remoteDataSource: remoteDataSource,
        localDataSource: localDataSource,
      );
    });

    test('login_whenRemoteSucceeds_thenReturnsSession', () async {
      const session = AuthSessionModel(
        user: UserModel(
          id: 'user-1',
          username: 'mel',
          email: 'mel@example.com',
          fullName: 'Mel Vyn',
          roles: ['ROLE_CLIENT'],
          reputationScore: 1,
        ),
        accessToken: 'access',
        refreshToken: 'refresh',
      );
      when(
        () => remoteDataSource.login(
          email: 'mel@example.com',
          password: 'password',
        ),
      ).thenAnswer((_) async => session);

      final result = await repository.login(
        email: 'mel@example.com',
        password: 'password',
      );

      expect(result, right<Failure, AuthSession>(session));
      // What the next app start will find.
      expect(await repository.getSavedUser(), session.user);
    });

    test('login_whenDioExceptionHasFailure_thenReturnsMappedFailure', () async {
      const failure = UnauthorizedFailure('Invalid credentials');
      when(
        () => remoteDataSource.login(
          email: 'mel@example.com',
          password: 'wrong',
        ),
      ).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/login'),
          error: failure,
        ),
      );

      final result = await repository.login(
        email: 'mel@example.com',
        password: 'wrong',
      );

      expect(result, left<Failure, AuthSession>(failure));
    });

    test('logout_whenServerUnreachable_stillClearsEverythingLocal', () async {
      storage.values.addAll({
        SessionTokens.accessTokenKey: 'access',
        SessionTokens.refreshTokenKey: 'refresh',
        AuthLocalDataSourceImpl.userKey: '{"id":"user-1"}',
      });
      when(() => remoteDataSource.logout('refresh')).thenThrow(
        DioException(requestOptions: RequestOptions(path: '/logout')),
      );

      await repository.logout();

      verify(() => remoteDataSource.logout('refresh')).called(1);
      expect(storage.values, isEmpty);
      expect(cachesCleared, isTrue);
    });
  });
}
