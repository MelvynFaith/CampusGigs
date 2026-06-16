import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/repositories/notification_repository.dart';

final class GetNotificationUnreadCountUseCase {
  final NotificationRepository repository;

  const GetNotificationUnreadCountUseCase(this.repository);

  Future<Either<Failure, int>> call() {
    return repository.unreadCount();
  }
}
