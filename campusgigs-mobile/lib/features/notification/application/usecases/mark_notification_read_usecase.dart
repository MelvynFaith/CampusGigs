import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/repositories/notification_repository.dart';

final class MarkNotificationReadUseCase {
  final NotificationRepository repository;

  const MarkNotificationReadUseCase(this.repository);

  Future<Either<Failure, Unit>> call(String notificationId) {
    return repository.markRead(notificationId);
  }
}
