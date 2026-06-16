import 'package:dio/dio.dart';

import '../error/failures.dart';

final class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    handler.next(
      err.copyWith(error: _mapFailure(err)),
    );
  }

  Failure _mapFailure(DioException err) {
    final statusCode = err.response?.statusCode;
    final message = _messageFrom(err);

    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.connectionError) {
      return NetworkFailure(message);
    }

    if (statusCode == null) {
      return NetworkFailure(message);
    }

    return switch (statusCode) {
      400 || 422 => ValidationFailure(message, _validationErrorsFrom(err)),
      401 || 403 => UnauthorizedFailure(message),
      404 => NotFoundFailure(message),
      >= 500 => ServerFailure(message, _errorCodeFrom(err)),
      _ => NetworkFailure(message),
    };
  }

  String _messageFrom(DioException err) {
    final data = err.response?.data;
    if (data is Map<String, dynamic>) {
      final message = data['message'];
      if (message is String && message.isNotEmpty) {
        return message;
      }
    }

    return err.message ?? 'Network request failed';
  }

  String _errorCodeFrom(DioException err) {
    final data = err.response?.data;
    if (data is Map<String, dynamic>) {
      final errorCode = data['errorCode'];
      if (errorCode is String && errorCode.isNotEmpty) {
        return errorCode;
      }
    }

    return 'SERVER_ERROR';
  }

  Map<String, String> _validationErrorsFrom(DioException err) {
    final data = err.response?.data;
    if (data is! Map<String, dynamic>) {
      return const {};
    }

    final errors = data['errors'];
    if (errors is! Map) {
      return const {};
    }

    return errors.map(
      (key, value) => MapEntry(key.toString(), value.toString()),
    );
  }
}
