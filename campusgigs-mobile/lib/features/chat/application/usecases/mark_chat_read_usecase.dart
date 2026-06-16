import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/repositories/chat_repository.dart';

final class MarkChatReadUseCase {
  final ChatRepository repository;

  const MarkChatReadUseCase(this.repository);

  Future<Either<Failure, Unit>> call(String contractId) {
    return repository.markRead(contractId);
  }
}
