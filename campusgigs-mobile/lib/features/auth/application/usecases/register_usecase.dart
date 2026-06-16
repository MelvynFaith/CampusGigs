import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';

final class RegisterParams extends Equatable {
  final String username;
  final String email;
  final String password;
  final String fullName;
  final List<String> roles;

  const RegisterParams({
    required this.username,
    required this.email,
    required this.password,
    required this.fullName,
    required this.roles,
  });

  @override
  List<Object> get props => [username, email, password, fullName, roles];
}

final class RegisterUseCase {
  final AuthRepository repository;

  const RegisterUseCase(this.repository);

  Future<Either<Failure, AuthSession>> call(RegisterParams params) {
    return repository.register(
      username: params.username,
      email: params.email,
      password: params.password,
      fullName: params.fullName,
      roles: params.roles,
    );
  }
}
