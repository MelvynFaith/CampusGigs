import 'package:dartz/dartz.dart';

extension EitherExtensions<L, R> on Either<L, R> {
  bool get isLeft => fold((_) => true, (_) => false);

  bool get isRight => fold((_) => false, (_) => true);

  L? get leftOrNull => fold((left) => left, (_) => null);

  R? get rightOrNull => fold((_) => null, (right) => right);

  R getOrElseValue(R fallback) => getOrElse(() => fallback);
}
