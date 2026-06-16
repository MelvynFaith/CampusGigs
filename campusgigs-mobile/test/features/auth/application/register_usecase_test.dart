import 'package:campusgigs_mobile/core/error/failures.dart';
import 'package:campusgigs_mobile/features/auth/application/usecases/register_usecase.dart';
import 'package:campusgigs_mobile/features/auth/domain/entities/user_entity.dart';
import 'package:campusgigs_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  group('RegisterUseCase', () {
    late _MockAuthRepository repository;
    late RegisterUseCase useCase;

    setUp(() {
      repository = _MockAuthRepository();
      useCase = RegisterUseCase(repository);
    });

    test('call_whenRepositorySucceeds_thenReturnsAuthSession', () async {
      const session = AuthSession(
        user: UserEntity(
          id: 'user-1',
          username: 'mel',
          email: 'mel@example.com',
          fullName: 'Mel Vyn',
          roles: ['ROLE_FREELANCER'],
          reputationScore: 1,
        ),
        accessToken: 'access',
        refreshToken: 'refresh',
      );
      when(
        () => repository.register(
          username: 'mel',
          email: 'mel@example.com',
          password: 'password',
          fullName: 'Mel Vyn',
          roles: ['ROLE_FREELANCER'],
        ),
      ).thenAnswer((_) async => right(session));

      final result = await useCase(
        const RegisterParams(
          username: 'mel',
          email: 'mel@example.com',
          password: 'password',
          fullName: 'Mel Vyn',
          roles: ['ROLE_FREELANCER'],
        ),
      );

      expect(result, right<Failure, AuthSession>(session));
    });

    test('call_whenRepositoryFails_thenReturnsFailure', () async {
      const failure = ValidationFailure('Invalid request', {});
      when(
        () => repository.register(
          username: 'mel',
          email: 'bad-email',
          password: 'password',
          fullName: 'Mel Vyn',
          roles: ['ROLE_CLIENT'],
        ),
      ).thenAnswer((_) async => left(failure));

      final result = await useCase(
        const RegisterParams(
          username: 'mel',
          email: 'bad-email',
          password: 'password',
          fullName: 'Mel Vyn',
          roles: ['ROLE_CLIENT'],
        ),
      );

      expect(result, left<Failure, AuthSession>(failure));
    });
  });
}
