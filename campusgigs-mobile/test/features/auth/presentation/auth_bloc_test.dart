import 'package:campusgigs_mobile/core/network/auth_interceptor.dart';
import 'package:campusgigs_mobile/features/auth/application/usecases/login_usecase.dart';
import 'package:campusgigs_mobile/features/auth/application/usecases/register_usecase.dart';
import 'package:campusgigs_mobile/features/auth/domain/entities/user_entity.dart';
import 'package:campusgigs_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:campusgigs_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:campusgigs_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:campusgigs_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class _MockAuthRepository extends Mock implements AuthRepository {}

final class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  group('AuthBloc', () {
    late _MockAuthRepository repository;
    late _MockSecureStorage secureStorage;
    late AuthBloc bloc;

    const session = AuthSession(
      user: UserEntity(
        id: 'user-1',
        username: 'mel',
        email: 'mel@example.com',
        fullName: 'Mel Vyn',
        roles: ['ROLE_ADMIN'],
        reputationScore: 1,
      ),
      accessToken: 'access',
      refreshToken: 'refresh',
    );

    setUp(() {
      repository = _MockAuthRepository();
      secureStorage = _MockSecureStorage();
      bloc = AuthBloc(
        loginUseCase: LoginUseCase(repository),
        registerUseCase: RegisterUseCase(repository),
        secureStorage: secureStorage,
      );
    });

    tearDown(() async {
      await bloc.close();
    });

    test('login_whenSuccessful_thenStoresTokensAndAuthenticates', () async {
      when(
        () => repository.login(
          email: 'mel@example.com',
          password: 'password',
        ),
      ).thenAnswer((_) async => right(session));
      when(
        () => secureStorage.write(
          key: AuthInterceptor.accessTokenKey,
          value: 'access',
        ),
      ).thenAnswer((_) async {});
      when(
        () => secureStorage.write(
          key: AuthInterceptor.refreshTokenKey,
          value: 'refresh',
        ),
      ).thenAnswer((_) async {});

      final states = expectLater(
        bloc.stream,
        emitsInOrder([
          const AuthLoading(),
          AuthAuthenticated(session.user),
        ]),
      );

      bloc.add(
        const AuthLoginRequested(
          LoginParams(
            email: 'mel@example.com',
            password: 'password',
          ),
        ),
      );
      await untilCalled(
        () => secureStorage.write(
          key: AuthInterceptor.refreshTokenKey,
          value: 'refresh',
        ),
      );
      await states;

      expect(bloc.isAuthenticated, isTrue);
      expect(bloc.isAdmin, isTrue);
    });
  });
}
