import 'package:dartz/dartz.dart';

import '../../../../core/attachments/attachment_upload.dart';
import '../../../../core/error/failures.dart';
import '../entities/chat_message_entity.dart';

abstract interface class ChatRepository {
  /// Returns messages newest-first. [before] is a cursor (the createdAt of the
  /// oldest message already loaded) used for pagination.
  Future<Either<Failure, List<ChatMessageEntity>>> getMessages(
    String contractId, {
    DateTime? before,
    int? size,
  });

  Future<Either<Failure, ChatMessageEntity>> sendMessage(
    String contractId, {
    String? body,
    List<AttachmentUpload> files,
  });

  Future<Either<Failure, Unit>> markRead(String contractId);

  Future<Either<Failure, int>> unreadCount(String contractId);
}
