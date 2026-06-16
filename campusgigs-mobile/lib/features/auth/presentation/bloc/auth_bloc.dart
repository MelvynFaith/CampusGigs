import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/network/auth_interceptor.dart';
import '../../../../core/router/app_router.dart' as app_router;
import '../../application/usecases/login_usecase.dart';
import '../../application/usecases/register_usecase.dart';
import 'auth_event.dart';
import 'auth_state.dart';

final class AuthBloc extends Bloc<AuthEvent, AuthState>
    implements app_router.AuthBloc {
  final LoginUseCase loginUseCase;
  final RegisterUseCase registerUseCase;
  final FlutterSecureStorage secureStorage;

  AuthBloc({
    required this.loginUseCase,
    required this.registerUseCase,
    FlutterSecureStorage? secureStorage,
  })  : secureStorage = secureStorage ?? const FlutterSecureStorage(),
        super(const AuthUnauthenticated()) {
    on<AuthLoginRequested>(_onLoginRequested);
    on<AuthRegisterRequested>(_onRegisterRequested);
    on<AuthLogoutRequested>(_onLogoutRequested);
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
        await _storeTokens(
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
        await _storeTokens(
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
    await secureStorage.delete(key: AuthInterceptor.accessTokenKey);
    await secureStorage.delete(key: AuthInterceptor.refreshTokenKey);
    emit(const AuthUnauthenticated());
  }

  Future<void> _storeTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await secureStorage.write(
      key: AuthInterceptor.accessTokenKey,
      value: accessToken,
    );
    await secureStorage.write(
      key: AuthInterceptor.refreshTokenKey,
      value: refreshToken,
    );
  }
}
