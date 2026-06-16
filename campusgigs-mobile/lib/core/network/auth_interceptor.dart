import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/api_constants.dart';
import '../constants/route_constants.dart';

final class AuthNavigationEvent {
  final String route;

  const AuthNavigationEvent(this.route);
}

final class AuthInterceptor extends Interceptor {
  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static Completer<void>? _refreshCompleter;

  static final StreamController<AuthNavigationEvent> _navigationController =
      StreamController<AuthNavigationEvent>.broadcast();

  final FlutterSecureStorage secureStorage;
  final Dio refreshDio;

  AuthInterceptor({
    FlutterSecureStorage? secureStorage,
    Dio? refreshDio,
  })  : secureStorage = secureStorage ?? const FlutterSecureStorage(),
        refreshDio = refreshDio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl,
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 15),
              ),
            );

  static Stream<AuthNavigationEvent> get navigationEvents {
    return _navigationController.stream;
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final isAuthEndpoint = options.path == ApiConstants.login ||
        options.path == ApiConstants.register;
    if (!isAuthEndpoint) {
      final token = await secureStorage.read(key: accessTokenKey);
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode != 401 ||
        _isRefreshRequest(err.requestOptions)) {
      handler.next(err);
      return;
    }

    try {
      await _refreshToken();
      final response = await _retry(err.requestOptions);
      handler.resolve(response);
    } on Object {
      await _clearTokens();
      _navigationController
          .add(const AuthNavigationEvent(RouteConstants.login));
      handler.next(err);
    }
  }

  bool _isRefreshRequest(RequestOptions options) {
    return options.path == ApiConstants.refresh;
  }

  Future<void> _refreshToken() async {
    if (_refreshCompleter != null) {
      await _refreshCompleter!.future;
      return;
    }

    _refreshCompleter = Completer<void>();
    try {
      final refreshToken = await secureStorage.read(key: refreshTokenKey);
      if (refreshToken == null || refreshToken.isEmpty) {
        throw DioException(
          requestOptions: RequestOptions(path: ApiConstants.refresh),
          type: DioExceptionType.unknown,
        );
      }

      final response = await refreshDio.post<Map<String, dynamic>>(
        ApiConstants.refresh,
        data: {'refreshToken': refreshToken},
      );
      final tokens = _extractTokens(response.data);

      await secureStorage.write(
        key: accessTokenKey,
        value: tokens.accessToken,
      );
      await secureStorage.write(
        key: refreshTokenKey,
        value: tokens.refreshToken,
      );

      _refreshCompleter!.complete();
    } on Object catch (error) {
      _refreshCompleter!.completeError(error);
      _refreshCompleter!.future.ignore();
      rethrow;
    } finally {
      _refreshCompleter = null;
    }
  }

  Future<Response<dynamic>> _retry(RequestOptions requestOptions) async {
    final token = await secureStorage.read(key: accessTokenKey);
    final options = Options(
      method: requestOptions.method,
      headers: Map<String, dynamic>.from(requestOptions.headers)
        ..['Authorization'] = 'Bearer $token',
      responseType: requestOptions.responseType,
      contentType: requestOptions.contentType,
      followRedirects: requestOptions.followRedirects,
      receiveDataWhenStatusError: requestOptions.receiveDataWhenStatusError,
      extra: requestOptions.extra,
    );

    return refreshDio.request<dynamic>(
      requestOptions.path,
      data: requestOptions.data,
      queryParameters: requestOptions.queryParameters,
      options: options,
      cancelToken: requestOptions.cancelToken,
      onReceiveProgress: requestOptions.onReceiveProgress,
      onSendProgress: requestOptions.onSendProgress,
    );
  }

  Future<void> _clearTokens() async {
    await secureStorage.delete(key: accessTokenKey);
    await secureStorage.delete(key: refreshTokenKey);
  }

  _TokenPair _extractTokens(Map<String, dynamic>? payload) {
    final data = payload?['data'];
    final tokenContainer = data is Map<String, dynamic> ? data : payload;
    final accessToken = tokenContainer?['accessToken'];
    final refreshToken = tokenContainer?['refreshToken'];

    if (accessToken is! String ||
        accessToken.isEmpty ||
        refreshToken is! String ||
        refreshToken.isEmpty) {
      throw DioException(
        requestOptions: RequestOptions(path: ApiConstants.refresh),
        type: DioExceptionType.badResponse,
      );
    }

    return _TokenPair(accessToken, refreshToken);
  }
}

final class _TokenPair {
  final String accessToken;
  final String refreshToken;

  const _TokenPair(this.accessToken, this.refreshToken);
}
