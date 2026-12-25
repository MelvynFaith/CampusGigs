import 'package:campusgigs_mobile/core/network/session_tokens.dart';
import 'package:campusgigs_mobile/features/auth/application/usecases/login_usecase.dart';
import 'package:campusgigs_mobile/features/auth/application/usecases/register_usecase.dart';
import 'package:campusgigs_mobile/features/auth/domain/entities/user_entity.dart';
import 'package:campusgigs_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:campusgigs_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:campusgigs_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:campusgigs_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../core/network/fakes.dart';

final class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  group('AuthBloc', () {
    late _MockAuthRepository repository;
    late SessionTokens tokens;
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
      tokens = SessionTokens(storage: FakeSecureStorage());
      bloc = AuthBloc(
        loginUseCase: LoginUseCase(repository),
        registerUseCase: RegisterUseCase(repository),
        tokens: tokens,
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
      await states;

      expect(bloc.isAuthenticated, isTrue);
      expect(bloc.isAdmin, isTrue);
      expect(await tokens.accessToken(), 'access');
      expect(await tokens.refreshToken(), 'refresh');
    });

    test('expiredSession_signsTheUserOut', () async {
      when(
        () => repository.login(email: 'mel@example.com', password: 'password'),
      ).thenAnswer((_) async => right(session));
      bloc.add(
        const AuthLoginRequested(
          LoginParams(email: 'mel@example.com', password: 'password'),
        ),
      );
      await bloc.stream.firstWhere((state) => state is AuthAuthenticated);
      await tokens.clear();

      await expectLater(
        tokens.refresh(rejectedToken: 'access'),
        throwsA(isA<SessionExpiredException>()),
      );
      await pumpEventQueue();

      expect(bloc.isAuthenticated, isFalse);
    });
  });
}
