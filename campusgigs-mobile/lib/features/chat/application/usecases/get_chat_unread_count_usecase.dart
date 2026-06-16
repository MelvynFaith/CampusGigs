import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/repositories/chat_repository.dart';

final class GetChatUnreadCountUseCase {
  final ChatRepository repository;

  const GetChatUnreadCountUseCase(this.repository);

  Future<Either<Failure, int>> call(String contractId) {
    return repository.unreadCount(contractId);
  }
}
