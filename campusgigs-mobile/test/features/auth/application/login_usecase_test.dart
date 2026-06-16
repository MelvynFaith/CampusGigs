import 'package:campusgigs_mobile/core/error/failures.dart';
import 'package:campusgigs_mobile/features/auth/application/usecases/login_usecase.dart';
import 'package:campusgigs_mobile/features/auth/domain/entities/user_entity.dart';
import 'package:campusgigs_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  group('LoginUseCase', () {
    late _MockAuthRepository repository;
    late LoginUseCase useCase;

    setUp(() {
      repository = _MockAuthRepository();
      useCase = LoginUseCase(repository);
    });

    test('call_whenRepositorySucceeds_thenReturnsAuthSession', () async {
      const session = AuthSession(
        user: UserEntity(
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
        () => repository.login(
          email: 'mel@example.com',
          password: 'password',
        ),
      ).thenAnswer((_) async => right(session));

      final result = await useCase(
        const LoginParams(
          email: 'mel@example.com',
          password: 'password',
        ),
      );

      expect(result, right<Failure, AuthSession>(session));
    });

    test('call_whenRepositoryFails_thenReturnsFailure', () async {
      const failure = UnauthorizedFailure('Invalid credentials');
      when(
        () => repository.login(
          email: 'mel@example.com',
          password: 'wrong',
        ),
      ).thenAnswer((_) async => left(failure));

      final result = await useCase(
        const LoginParams(
          email: 'mel@example.com',
          password: 'wrong',
        ),
      );

      expect(result, left<Failure, AuthSession>(failure));
    });
  });
}
