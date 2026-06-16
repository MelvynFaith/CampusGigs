import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/attachments/attachment_upload.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/chat_message_entity.dart';
import '../../domain/repositories/chat_repository.dart';

final class SendChatMessageParams extends Equatable {
  final String contractId;
  final String? body;
  final List<AttachmentUpload> files;

  const SendChatMessageParams({
    required this.contractId,
    this.body,
    this.files = const [],
  });

  @override
  List<Object?> get props => [contractId, body, files];
}

final class SendChatMessageUseCase {
  final ChatRepository repository;

  const SendChatMessageUseCase(this.repository);

  Future<Either<Failure, ChatMessageEntity>> call(
    SendChatMessageParams params,
  ) {
    return repository.sendMessage(
      params.contractId,
      body: params.body,
      files: params.files,
    );
  }
}
