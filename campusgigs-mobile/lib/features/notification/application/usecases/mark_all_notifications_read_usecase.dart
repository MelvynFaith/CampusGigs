import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/repositories/notification_repository.dart';

final class MarkAllNotificationsReadUseCase {
  final NotificationRepository repository;

  const MarkAllNotificationsReadUseCase(this.repository);

  Future<Either<Failure, Unit>> call() {
    return repository.markAllRead();
  }
}
