import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';

final class RefreshUserUseCase {
  final AuthRepository repository;

  const RefreshUserUseCase(this.repository);

  Future<Either<Failure, UserEntity>> call() => repository.refreshUser();
}
