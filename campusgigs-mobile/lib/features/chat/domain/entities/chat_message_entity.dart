import 'package:equatable/equatable.dart';

import 'chat_attachment_entity.dart';

class ChatMessageEntity extends Equatable {
  final String id;
  final String contractId;
  final String senderId;
  final String senderUsername;
  final String? body;
  final List<ChatAttachmentEntity> attachments;
  final DateTime createdAt;

  const ChatMessageEntity({
    required this.id,
    required this.contractId,
    required this.senderId,
    required this.senderUsername,
    required this.body,
    required this.attachments,
    required this.createdAt,
  });

  bool isMine(String currentUserId) => senderId == currentUserId;

  @override
  List<Object?> get props => [
        id,
        contractId,
        senderId,
        senderUsername,
        body,
        attachments,
        createdAt,
      ];
}
