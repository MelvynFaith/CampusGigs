import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/chat_message_entity.dart';

sealed class ChatState extends Equatable {
  const ChatState();

  @override
  List<Object?> get props => [];
}

final class ChatInitial extends ChatState {
  const ChatInitial();
}

final class ChatLoading extends ChatState {
  const ChatLoading();
}

/// Messages are held oldest-first so the list renders top-to-bottom with the
/// newest message at the bottom.
final class ChatLoaded extends ChatState {
  final List<ChatMessageEntity> messages;
  final bool hasMore;
  final bool isLoadingMore;
  final bool isSending;

  /// One-shot error surfaced for a failed send/load-more; the page shows it in
  /// a SnackBar and it is cleared on the next emission.
  final Failure? actionError;

  const ChatLoaded({
    required this.messages,
    required this.hasMore,
    this.isLoadingMore = false,
    this.isSending = false,
    this.actionError,
  });

  ChatLoaded copyWith({
    List<ChatMessageEntity>? messages,
    bool? hasMore,
    bool? isLoadingMore,
    bool? isSending,
    Failure? actionError,
    bool clearActionError = false,
  }) {
    return ChatLoaded(
      messages: messages ?? this.messages,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isSending: isSending ?? this.isSending,
      actionError: clearActionError ? null : (actionError ?? this.actionError),
    );
  }

  @override
  List<Object?> get props => [
        messages,
        hasMore,
        isLoadingMore,
        isSending,
        actionError,
      ];
}

final class ChatError extends ChatState {
  final Failure failure;

  const ChatError(this.failure);

  @override
  List<Object?> get props => [failure];
}
