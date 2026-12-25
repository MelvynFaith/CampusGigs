import 'package:campusgigs_mobile/core/constants/api_constants.dart';
import 'package:campusgigs_mobile/core/network/auth_interceptor.dart';
import 'package:campusgigs_mobile/core/network/session_tokens.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

const _refreshed =
    '{"data":{"accessToken":"new-access","refreshToken":"new-refresh"}}';

void main() {
  group('AuthInterceptor', () {
    late FakeSecureStorage storage;
    late SessionTokens tokens;
    late FakeAdapter api;
    late FakeAdapter refreshApi;
    late Dio dio;
    late int expiredCount;

    /// The API accepts only [validToken]; refreshing answers with [refresh].
    void setUpApi({
      String validToken = 'new-access',
      required Future<ResponseBody> Function() refresh,
      int statusWhenValid = 200,
    }) {
      storage = FakeSecureStorage({
        SessionTokens.accessTokenKey: 'old-access',
        SessionTokens.refreshTokenKey: 'old-refresh',
      });
      api = FakeAdapter((options) async {
        final isValid = options.headers['Authorization'] == 'Bearer $validToken';
        return jsonBody(isValid ? statusWhenValid : 401);
      });
      refreshApi = FakeAdapter((_) => refresh());
      tokens = SessionTokens(
        storage: storage,
        dio: Dio()..httpClientAdapter = refreshApi,
      );
      expiredCount = 0;
      tokens.expired.listen((_) => expiredCount++);
      dio = Dio()..httpClientAdapter = api;
      dio.interceptors.add(
        AuthInterceptor(
          tokens: tokens,
          retryDio: Dio()..httpClientAdapter = api,
        ),
      );
    }

    test('adds the stored token', () async {
      setUpApi(
        validToken: 'old-access',
        refresh: () async => jsonBody(500),
      );

      final response = await dio.get<dynamic>('/secure');

      expect(response.statusCode, 200);
      expect(refreshApi.requests, isEmpty);
    });

    test('refreshes once for parallel requests and retries them', () async {
      setUpApi(refresh: () async => jsonBody(200, _refreshed));

      final responses = await Future.wait([
        for (var i = 0; i < 5; i++) dio.get<dynamic>('/secure/$i'),
      ]);

      expect(responses.map((r) => r.statusCode), everyElement(200));
      expect(refreshApi.requests, hasLength(1));
      expect(await tokens.refreshToken(), 'new-refresh');
    });

    test('resends an upload', () async {
      setUpApi(refresh: () async => jsonBody(200, _refreshed));

      final response = await dio.post<dynamic>(
        '/upload',
        data: FormData.fromMap({
          'file': MultipartFile.fromBytes([1, 2, 3], filename: 'a.png'),
        }),
      );

      expect(response.statusCode, 200);
      expect(api.requests, hasLength(2));
    });

    test('ends the session when the server rejects the refresh', () async {
      setUpApi(refresh: () async => jsonBody(401));

      await expectLater(
        dio.get<dynamic>('/secure'),
        throwsA(isA<DioException>()),
      );
      await pumpEventQueue();

      expect(expiredCount, 1);
      expect(storage.values, isEmpty);
    });

    test('keeps the session when refreshing fails for another reason',
        () async {
      setUpApi(refresh: () => throw Exception('offline'));

      await expectLater(
        dio.get<dynamic>('/secure'),
        throwsA(isA<DioException>()),
      );
      await pumpEventQueue();

      expect(expiredCount, 0);
      expect(storage.values, hasLength(2));
    });

    test('keeps the session when the retried request fails', () async {
      setUpApi(
        refresh: () async => jsonBody(200, _refreshed),
        statusWhenValid: 500,
      );

      await expectLater(
        dio.get<dynamic>('/secure'),
        throwsA(
          isA<DioException>().having((e) => e.response?.statusCode, 'status', 500),
        ),
      );
      await pumpEventQueue();

      expect(expiredCount, 0);
      expect(await tokens.accessToken(), 'new-access');
    });

    test('does not refresh after a wrong password', () async {
      setUpApi(refresh: () async => jsonBody(200, _refreshed));

      await expectLater(
        dio.post<dynamic>(ApiConstants.login),
        throwsA(isA<DioException>()),
      );

      expect(refreshApi.requests, isEmpty);
    });
  });
}
