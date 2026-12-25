import 'package:dio/dio.dart';

import '../constants/api_constants.dart';
import 'session_tokens.dart';

/// Adds the access token to requests. When it has expired, gets a new one and
/// sends the request once more.
final class AuthInterceptor extends Interceptor {
  static const String _authorization = 'Authorization';
  static const Set<String> _publicPaths = {
    ApiConstants.login,
    ApiConstants.register,
    ApiConstants.refresh,
    ApiConstants.logout,
  };

  final SessionTokens tokens;

  /// Sends the retry. Has no interceptors, so it cannot loop.
  final Dio retryDio;

  AuthInterceptor({required this.tokens, Dio? retryDio})
      : retryDio = retryDio ?? Dio();

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_publicPaths.contains(options.path) &&
        !options.headers.containsKey(_authorization)) {
      final token = await tokens.accessToken();
      if (token != null) {
        options.headers[_authorization] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final request = err.requestOptions;
    // A 401 from login means a wrong password, not an expired session.
    if (err.response?.statusCode != 401 ||
        _publicPaths.contains(request.path)) {
      handler.next(err);
      return;
    }

    final String token;
    try {
      token = await tokens.refresh(rejectedToken: _bearer(request));
    } on DioException catch (refreshError) {
      // Offline: keep the session and report the network problem.
      handler.next(refreshError);
      return;
    } on Object {
      handler.next(err);
      return;
    }

    try {
      handler.resolve(await _retry(request, token));
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  Future<Response<dynamic>> _retry(RequestOptions request, String token) {
    final data = request.data;
    return retryDio.fetch<dynamic>(
      request.copyWith(
        // An upload can be read only once.
        data: data is FormData ? data.clone() : data,
        headers: {...request.headers, _authorization: 'Bearer $token'},
      ),
    );
  }

  String? _bearer(RequestOptions request) {
    final header = request.headers[_authorization];
    return header is String ? header.replaceFirst('Bearer ', '') : null;
  }
}
