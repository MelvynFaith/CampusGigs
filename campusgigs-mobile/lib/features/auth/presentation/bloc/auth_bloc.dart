import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/session_tokens.dart';
import '../../../../core/router/app_router.dart' as app_router;
import '../../application/usecases/get_saved_user_usecase.dart';
import '../../application/usecases/login_usecase.dart';
import '../../application/usecases/logout_usecase.dart';
import '../../application/usecases/refresh_user_usecase.dart';
import '../../application/usecases/register_usecase.dart';
import '../../domain/entities/user_entity.dart';
import 'auth_event.dart';
import 'auth_state.dart';

final class AuthBloc extends Bloc<AuthEvent, AuthState>
    implements app_router.AuthBloc {
  final LoginUseCase loginUseCase;
  final RegisterUseCase registerUseCase;
  final GetSavedUserUseCase getSavedUserUseCase;
  final RefreshUserUseCase refreshUserUseCase;
  final LogoutUseCase logoutUseCase;
  final SessionTokens tokens;
  late final StreamSubscription<void> _expiredSubscription;

  AuthBloc({
    required this.loginUseCase,
    required this.registerUseCase,
    required this.getSavedUserUseCase,
    required this.refreshUserUseCase,
    required this.logoutUseCase,
    required this.tokens,
  }) : super(const AuthRestoring()) {
    on<AuthRestoreRequested>(_onRestoreRequested);
    on<AuthLoginRequested>(_onLoginRequested);
    on<AuthRegisterRequested>(_onRegisterRequested);
    on<AuthLogoutRequested>(_onLogoutRequested);
    _expiredSubscription =
        tokens.expired.listen((_) => add(const AuthLogoutRequested()));
  }

  @override
  bool get isAuthenticated => state is AuthAuthenticated;

  @override
  bool get isAdmin {
    final currentState = state;
    return currentState is AuthAuthenticated && currentState.user.isAdmin;
  }

  Future<void> _onRestoreRequested(
    AuthRestoreRequested event,
    Emitter<AuthState> emit,
  ) async {
    UserEntity? savedUser;
    try {
      savedUser = await getSavedUserUseCase();
    } on Object {
      // Unreadable storage must not lock the user out. They can sign in again.
      savedUser = null;
    }
    if (savedUser == null) {
      emit(const AuthUnauthenticated());
      return;
    }

    emit(AuthAuthenticated(savedUser));
    final result = await refreshUserUseCase();
    result.fold((_) {}, (user) {
      if (isAuthenticated) {
        emit(AuthAuthenticated(user));
      }
    });
  }

  Future<void> _onLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    final result = await loginUseCase(event.params);
    result.fold(
      (failure) => emit(AuthFailure(failure)),
      (session) => emit(AuthAuthenticated(session.user)),
    );
  }

  Future<void> _onRegisterRequested(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    final result = await registerUseCase(event.params);
    result.fold(
      (failure) => emit(AuthFailure(failure)),
      (session) => emit(AuthAuthenticated(session.user)),
    );
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthUnauthenticated());
    await logoutUseCase();
  }

  @override
  Future<void> close() async {
    await _expiredSubscription.cancel();
    return super.close();
  }
}
