sealed class Failure {
  final String message;

  const Failure(this.message);
}

final class NetworkFailure extends Failure {
  const NetworkFailure(super.message);
}

final class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure(super.message);
}

final class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message);
}

final class ValidationFailure extends Failure {
  final Map<String, String> errors;

  const ValidationFailure(super.message, this.errors);
}

final class ServerFailure extends Failure {
  final String errorCode;

  const ServerFailure(super.message, this.errorCode);
}

final class CacheFailure extends Failure {
  const CacheFailure(super.message);
}
