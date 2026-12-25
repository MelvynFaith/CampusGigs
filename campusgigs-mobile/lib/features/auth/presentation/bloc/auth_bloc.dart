import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/session_tokens.dart';
import '../../../../core/router/app_router.dart' as app_router;
import '../../application/usecases/login_usecase.dart';
import '../../application/usecases/register_usecase.dart';
import 'auth_event.dart';
import 'auth_state.dart';

final class AuthBloc extends Bloc<AuthEvent, AuthState>
    implements app_router.AuthBloc {
  final LoginUseCase loginUseCase;
  final RegisterUseCase registerUseCase;
  final SessionTokens tokens;
  late final StreamSubscription<void> _expiredSubscription;

  AuthBloc({
    required this.loginUseCase,
    required this.registerUseCase,
    required this.tokens,
  }) : super(const AuthUnauthenticated()) {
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

  Future<void> _onLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    final result = await loginUseCase(event.params);
    await result.fold(
      (failure) async => emit(AuthFailure(failure)),
      (session) async {
        await tokens.save(
          accessToken: session.accessToken,
          refreshToken: session.refreshToken,
        );
        emit(AuthAuthenticated(session.user));
      },
    );
  }

  Future<void> _onRegisterRequested(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    final result = await registerUseCase(event.params);
    await result.fold(
      (failure) async => emit(AuthFailure(failure)),
      (session) async {
        await tokens.save(
          accessToken: session.accessToken,
          refreshToken: session.refreshToken,
        );
        emit(AuthAuthenticated(session.user));
      },
    );
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await tokens.clear();
    emit(const AuthUnauthenticated());
  }

  @override
  Future<void> close() async {
    await _expiredSubscription.cancel();
    return super.close();
  }
}
