import '../../domain/entities/chat_attachment_entity.dart';
import '../../domain/entities/chat_message_entity.dart';
import 'chat_attachment_model.dart';

final class ChatMessageModel extends ChatMessageEntity {
  const ChatMessageModel({
    required super.id,
    required super.contractId,
    required super.senderId,
    required super.senderUsername,
    required super.body,
    required super.attachments,
    required super.createdAt,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    final rawAttachments = json['attachments'];
    final attachments = rawAttachments is List
        ? rawAttachments
            .whereType<Map<String, dynamic>>()
            .map(ChatAttachmentModel.fromJson)
            .toList(growable: false)
        : const <ChatAttachmentModel>[];

    return ChatMessageModel(
      id: (json['id'] ?? json['messageId'] ?? '').toString(),
      contractId: (json['contractId'] ?? '').toString(),
      senderId: (json['senderId'] ?? '').toString(),
      senderUsername: (json['senderUsername'] ?? 'Unknown').toString(),
      body: json['body']?.toString(),
      attachments: attachments,
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString())
              ?.toLocal() ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'contractId': contractId,
      'senderId': senderId,
      'senderUsername': senderUsername,
      'body': body,
      'attachments': attachments
          .map(
            (attachment) => attachment is ChatAttachmentModel
                ? attachment.toJson()
                : ChatAttachmentModel(
                    id: attachment.id,
                    fileName: attachment.fileName,
                    contentType: attachment.contentType,
                    fileSize: attachment.fileSize,
                    downloadUrl: attachment.downloadUrl,
                  ).toJson(),
          )
          .toList(),
      'createdAt': createdAt.toUtc().toIso8601String(),
    };
  }

  static ChatMessageModel fromEntity(ChatMessageEntity entity) {
    return ChatMessageModel(
      id: entity.id,
      contractId: entity.contractId,
      senderId: entity.senderId,
      senderUsername: entity.senderUsername,
      body: entity.body,
      attachments: entity.attachments,
      createdAt: entity.createdAt,
    );
  }

  /// Builds a message from an SSE `chat-message` payload. Attachment URLs are
  /// not part of the push payload, so [attachments] is left empty here; callers
  /// refetch when [ChatMessageEntity.attachments] matters.
  factory ChatMessageModel.fromSsePayload(Map<String, dynamic> payload) {
    return ChatMessageModel(
      id: (payload['messageId'] ?? payload['id'] ?? '').toString(),
      contractId: (payload['contractId'] ?? '').toString(),
      senderId: (payload['senderId'] ?? '').toString(),
      senderUsername: (payload['senderUsername'] ?? 'Unknown').toString(),
      body: payload['body']?.toString(),
      attachments: const <ChatAttachmentEntity>[],
      createdAt: DateTime.tryParse((payload['createdAt'] ?? '').toString())
              ?.toLocal() ??
          DateTime.now(),
    );
  }
}
