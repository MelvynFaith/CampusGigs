import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/user_entity.dart';

abstract interface class AuthRepository {
  Future<Either<Failure, AuthSession>> login({
    required String email,
    required String password,
  });

  Future<Either<Failure, AuthSession>> register({
    required String username,
    required String email,
    required String password,
    required String fullName,
    required List<String> roles,
  });

  /// The user who was signed in when the app was last closed, or null.
  Future<UserEntity?> getSavedUser();

  Future<Either<Failure, UserEntity>> refreshUser();

  /// Always signs out on this device, also when the server is unreachable.
  Future<void> logout();
}
