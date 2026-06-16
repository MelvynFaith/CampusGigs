import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/notification_entity.dart';

abstract interface class NotificationRepository {
  Future<Either<Failure, List<NotificationEntity>>> getNotifications({
    DateTime? before,
    int? size,
  });

  Future<Either<Failure, int>> unreadCount();

  Future<Either<Failure, Unit>> markRead(String notificationId);

  Future<Either<Failure, Unit>> markAllRead();
}
