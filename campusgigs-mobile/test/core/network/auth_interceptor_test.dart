import 'dart:async';
import 'dart:typed_data';

import 'package:campusgigs_mobile/core/constants/route_constants.dart';
import 'package:campusgigs_mobile/core/network/auth_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

final class _FakeAdapter implements HttpClientAdapter {
  final int statusCode;
  RequestOptions? capturedOptions;

  _FakeAdapter(this.statusCode);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    capturedOptions = options;
    return ResponseBody.fromString('{}', statusCode);
  }
}

void main() {
  group('AuthInterceptor', () {
    late _MockSecureStorage storage;

    setUp(() {
      storage = _MockSecureStorage();
    });

    test('adds bearer token to outgoing requests', () async {
      final adapter = _FakeAdapter(200);
      final dio = Dio()..httpClientAdapter = adapter;
      dio.interceptors.add(AuthInterceptor(secureStorage: storage));

      when(() => storage.read(key: AuthInterceptor.accessTokenKey))
          .thenAnswer((_) async => 'access-token');

      await dio.get<dynamic>('/secure');

      expect(
        adapter.capturedOptions?.headers['Authorization'],
        'Bearer access-token',
      );
    });

    test('emits login navigation event when refresh fails', () async {
      final adapter = _FakeAdapter(401);
      final dio = Dio()..httpClientAdapter = adapter;
      dio.interceptors.add(AuthInterceptor(secureStorage: storage));

      when(() => storage.read(key: AuthInterceptor.accessTokenKey))
          .thenAnswer((_) async => null);
      when(() => storage.read(key: AuthInterceptor.refreshTokenKey))
          .thenAnswer((_) async => null);
      when(() => storage.delete(key: AuthInterceptor.accessTokenKey))
          .thenAnswer((_) async {});
      when(() => storage.delete(key: AuthInterceptor.refreshTokenKey))
          .thenAnswer((_) async {});

      final navigationExpectation = expectLater(
        AuthInterceptor.navigationEvents,
        emits(
          isA<AuthNavigationEvent>().having(
            (event) => event.route,
            'route',
            RouteConstants.login,
          ),
        ),
      );

      await expectLater(
        dio.get<dynamic>('/secure'),
        throwsA(isA<DioException>()),
      );
      await navigationExpectation;
    });
  });
}
