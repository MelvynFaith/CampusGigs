import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/chat_message_entity.dart';
import '../../domain/repositories/chat_repository.dart';

final class GetChatMessagesUseCase {
  final ChatRepository repository;

  const GetChatMessagesUseCase(this.repository);

  Future<Either<Failure, List<ChatMessageEntity>>> call(
    String contractId, {
    DateTime? before,
    int? size,
  }) {
    return repository.getMessages(contractId, before: before, size: size);
  }
}
