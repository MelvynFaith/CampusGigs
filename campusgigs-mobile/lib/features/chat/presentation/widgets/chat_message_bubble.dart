import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../shared/widgets/remote_attachment_view.dart';
import '../../domain/entities/chat_message_entity.dart';

final class ChatMessageBubble extends StatelessWidget {
  final ChatMessageEntity message;
  final bool mine;

  const ChatMessageBubble({
    required this.message,
    required this.mine,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final bg = mine ? AppColors.lime : AppColors.chip;
    final textColor = mine ? AppColors.onLime : AppColors.text;
    final hasBody = message.body != null && message.body!.trim().isNotEmpty;

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.75,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 5),
            bottomRight: Radius.circular(mine ? 5 : 18),
          ),
        ),
        child: Column(
          crossAxisAlignment:
              mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!mine)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  message.senderUsername,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text2,
                  ),
                ),
              ),
            if (hasBody)
              Text(
                message.body!.trim(),
                style: TextStyle(color: textColor),
              ),
            for (final attachment in message.attachments)
              RemoteAttachmentView(
                downloadUrl: attachment.downloadUrl,
                fileName: attachment.fileName,
                contentType: attachment.contentType,
                fileSize: attachment.fileSize,
                highlight: mine,
              ),
            const SizedBox(height: 2),
            Text(
              DateFormat('HH:mm').format(message.createdAt),
              style: TextStyle(
                fontSize: 10,
                color: mine
                    ? AppColors.onLime.withValues(alpha: 0.55)
                    : AppColors.text3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
