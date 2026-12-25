import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/api_constants.dart';

/// The server no longer accepts the stored session: the user must sign in.
final class SessionExpiredException implements Exception {
  const SessionExpiredException();
}

/// Stores the token pair and swaps an expired access token for a new one.
final class SessionTokens {
  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';

  final FlutterSecureStorage storage;
  final Dio _dio;
  final StreamController<void> _expired = StreamController<void>.broadcast();
  Future<String>? _refreshing;

  SessionTokens({
    this.storage = const FlutterSecureStorage(),
    Dio? dio,
  }) : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl,
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 15),
              ),
            );

  /// Fires when the server rejected the session, not on a network error.
  Stream<void> get expired => _expired.stream;

  Future<String?> accessToken() => _read(accessTokenKey);

  Future<String?> refreshToken() => _read(refreshTokenKey);

  Future<void> save({
    required String accessToken,
    required String refreshToken,
  }) async {
    await storage.write(key: accessTokenKey, value: accessToken);
    await storage.write(key: refreshTokenKey, value: refreshToken);
  }

  Future<void> clear() async {
    await storage.delete(key: accessTokenKey);
    await storage.delete(key: refreshTokenKey);
  }

  /// Returns a token to use instead of [rejectedToken]. Requests that fail
  /// together share one refresh, because each refresh token works only once.
  Future<String> refresh({required String? rejectedToken}) async {
    final current = await accessToken();
    if (current != null && current != rejectedToken) {
      return current;
    }
    return _refreshing ??= _refresh().whenComplete(() => _refreshing = null);
  }

  Future<String> _refresh() async {
    final usedToken = await refreshToken();
    if (usedToken == null) {
      return _expire();
    }

    final Response<Map<String, dynamic>> response;
    try {
      response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.refresh,
        data: {'refreshToken': usedToken},
      );
    } on DioException catch (error) {
      if (const [400, 401, 403].contains(error.response?.statusCode)) {
        return _expire();
      }
      rethrow;
    }

    if (await refreshToken() != usedToken) {
      // Signed out while the request was on its way.
      throw const SessionExpiredException();
    }
    final data = response.data?['data'];
    if (data
        case {
          'accessToken': final String newAccessToken,
          'refreshToken': final String newRefreshToken,
        }) {
      await save(accessToken: newAccessToken, refreshToken: newRefreshToken);
      return newAccessToken;
    }
    throw const FormatException('Unexpected refresh response');
  }

  Future<Never> _expire() async {
    await clear();
    _expired.add(null);
    throw const SessionExpiredException();
  }

  Future<String?> _read(String key) async {
    final value = await storage.read(key: key);
    return value == null || value.isEmpty ? null : value;
  }
}
