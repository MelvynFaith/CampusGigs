import 'package:equatable/equatable.dart';

import '../../application/usecases/login_usecase.dart';
import '../../application/usecases/register_usecase.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object> get props => [];
}

final class AuthLoginRequested extends AuthEvent {
  final LoginParams params;

  const AuthLoginRequested(this.params);

  @override
  List<Object> get props => [params];
}

final class AuthRegisterRequested extends AuthEvent {
  final RegisterParams params;

  const AuthRegisterRequested(this.params);

  @override
  List<Object> get props => [params];
}

/// Sent once at startup.
final class AuthRestoreRequested extends AuthEvent {
  const AuthRestoreRequested();
}

final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}
