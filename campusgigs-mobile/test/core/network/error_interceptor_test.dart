import 'dart:convert';
import 'dart:typed_data';

import 'package:campusgigs_mobile/core/error/failures.dart';
import 'package:campusgigs_mobile/core/network/error_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

final class _StatusAdapter implements HttpClientAdapter {
  final int statusCode;
  final Map<String, dynamic> body;

  const _StatusAdapter(this.statusCode, this.body);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

void main() {
  group('ErrorInterceptor', () {
    Future<Failure> failureFor(
      int statusCode,
      Map<String, dynamic> body,
    ) async {
      final dio = Dio()..httpClientAdapter = _StatusAdapter(statusCode, body);
      dio.interceptors.add(ErrorInterceptor());

      try {
        await dio.get<dynamic>('/failure');
        fail('Expected DioException');
      } on DioException catch (error) {
        return error.error! as Failure;
      }
    }

    test('maps 401 to UnauthorizedFailure', () async {
      final failure = await failureFor(401, {'message': 'Unauthorized'});

      expect(failure, isA<UnauthorizedFailure>());
      expect(failure.message, 'Unauthorized');
    });

    test('maps 404 to NotFoundFailure', () async {
      final failure = await failureFor(404, {'message': 'Missing'});

      expect(failure, isA<NotFoundFailure>());
      expect(failure.message, 'Missing');
    });

    test('maps validation statuses to ValidationFailure', () async {
      final failure = await failureFor(422, {
        'message': 'Validation failed',
        'errors': {'title': 'Required'},
      });

      expect(failure, isA<ValidationFailure>());
      expect((failure as ValidationFailure).errors, {'title': 'Required'});
    });

    test('maps server statuses to ServerFailure', () async {
      final failure = await failureFor(500, {
        'message': 'Server failed',
        'errorCode': 'INTERNAL_ERROR',
      });

      expect(failure, isA<ServerFailure>());
      expect((failure as ServerFailure).errorCode, 'INTERNAL_ERROR');
    });
  });
}
