sealed class AppException implements Exception {
  final String message;

  const AppException(this.message);

  @override
  String toString() => message;
}

final class NetworkException extends AppException {
  const NetworkException(super.message);
}

final class UnauthorizedException extends AppException {
  const UnauthorizedException(super.message);
}

final class NotFoundException extends AppException {
  const NotFoundException(super.message);
}

final class ValidationException extends AppException {
  final Map<String, String> errors;

  const ValidationException(super.message, this.errors);
}

final class ServerException extends AppException {
  final String errorCode;

  const ServerException(super.message, this.errorCode);
}

final class CacheException extends AppException {
  const CacheException(super.message);
}
