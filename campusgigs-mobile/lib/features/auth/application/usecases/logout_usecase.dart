import '../../domain/repositories/auth_repository.dart';

final class LogoutUseCase {
  final AuthRepository repository;

  const LogoutUseCase(this.repository);

  Future<void> call() => repository.logout();
}
