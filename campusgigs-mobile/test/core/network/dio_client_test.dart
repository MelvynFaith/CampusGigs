import 'package:campusgigs_mobile/core/constants/api_constants.dart';
import 'package:campusgigs_mobile/core/network/auth_interceptor.dart';
import 'package:campusgigs_mobile/core/network/dio_client.dart';
import 'package:campusgigs_mobile/core/network/error_interceptor.dart';
import 'package:campusgigs_mobile/core/network/session_tokens.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DioClient', () {
    test('configures base url, timeouts, and interceptors', () {
      final client = DioClient(SessionTokens());

      expect(client.dio.options.baseUrl, baseUrl);
      expect(client.dio.options.connectTimeout, const Duration(seconds: 10));
      expect(client.dio.options.receiveTimeout, const Duration(seconds: 15));
      expect(
        client.dio.interceptors.whereType<AuthInterceptor>(),
        hasLength(1),
      );
      expect(
        client.dio.interceptors.whereType<ErrorInterceptor>(),
        hasLength(1),
      );
    });
  });
}
