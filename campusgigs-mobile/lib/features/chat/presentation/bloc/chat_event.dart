import 'package:equatable/equatable.dart';

import '../../../../core/attachments/attachment_upload.dart';
import '../../../../core/network/sse_client.dart';

sealed class ChatEvent extends Equatable {
  const ChatEvent();

  @override
  List<Object?> get props => [];
}

/// Loads the newest page, opens the SSE stream and marks the thread read.
final class ChatStarted extends ChatEvent {
  final String contractId;
  final String taskId;
  final String jwt;

  const ChatStarted({
    required this.contractId,
    required this.taskId,
    required this.jwt,
  });

  @override
  List<Object?> get props => [contractId, taskId, jwt];
}

final class ChatLoadMoreRequested extends ChatEvent {
  const ChatLoadMoreRequested();
}

final class ChatMessageSubmitted extends ChatEvent {
  final String? body;
  final List<AttachmentUpload> files;

  const ChatMessageSubmitted({this.body, this.files = const []});

  @override
  List<Object?> get props => [body, files];
}

final class ChatSseReceived extends ChatEvent {
  final SseEvent event;

  const ChatSseReceived(this.event);

  @override
  List<Object?> get props => [event.type, event.payload];
}

final class ChatMarkReadRequested extends ChatEvent {
  const ChatMarkReadRequested();
}
