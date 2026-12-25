import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';

final class GetSavedUserUseCase {
  final AuthRepository repository;

  const GetSavedUserUseCase(this.repository);

  Future<UserEntity?> call() => repository.getSavedUser();
}
