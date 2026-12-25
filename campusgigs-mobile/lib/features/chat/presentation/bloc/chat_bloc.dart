import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/sse_client.dart';
import '../../application/usecases/get_chat_messages_usecase.dart';
import '../../application/usecases/mark_chat_read_usecase.dart';
import '../../application/usecases/send_chat_message_usecase.dart';
import '../../data/models/chat_message_model.dart';
import '../../domain/entities/chat_message_entity.dart';
import 'chat_event.dart';
import 'chat_state.dart';

final class ChatBloc extends Bloc<ChatEvent, ChatState> {
  static const int pageSize = 20;

  final GetChatMessagesUseCase getMessagesUseCase;
  final SendChatMessageUseCase sendMessageUseCase;
  final MarkChatReadUseCase markReadUseCase;

  /// A dedicated SSE connection so the chat stream never clobbers the shared
  /// task-feed [SseClient] singleton.
  final SseClient sseClient;

  String _contractId = '';
  StreamSubscription<SseEvent>? _sseSubscription;

  ChatBloc({
    required this.getMessagesUseCase,
    required this.sendMessageUseCase,
    required this.markReadUseCase,
    required this.sseClient,
  }) : super(const ChatInitial()) {
    on<ChatStarted>(_onStarted);
    on<ChatLoadMoreRequested>(_onLoadMore);
    on<ChatMessageSubmitted>(_onSubmitted);
    on<ChatSseReceived>(_onSseReceived);
    on<ChatMarkReadRequested>(_onMarkRead);
  }

  Future<void> _onStarted(ChatStarted event, Emitter<ChatState> emit) async {
    _contractId = event.contractId;
    emit(const ChatLoading());
    final result = await getMessagesUseCase(_contractId, size: pageSize);
    result.fold(
      (failure) => emit(ChatError(failure)),
      (messages) => emit(ChatLoaded(
        messages: _ascending(messages),
        hasMore: messages.length >= pageSize,
      )),
    );

    // Mark read *before* opening the SSE stream: connecting can be slow (or the
    // user may pop immediately), and gating mark-read behind it risks the BLoC
    // closing before the thread is ever marked read -> a permanently red badge.
    _markReadSilently();

    await _sseSubscription?.cancel();
    _sseSubscription =
        sseClient.stream.listen((sseEvent) => add(ChatSseReceived(sseEvent)));
    sseClient.connect(event.taskId);
  }

  Future<void> _onLoadMore(
    ChatLoadMoreRequested event,
    Emitter<ChatState> emit,
  ) async {
    final current = state;
    if (current is! ChatLoaded ||
        current.isLoadingMore ||
        !current.hasMore ||
        current.messages.isEmpty) {
      return;
    }
    emit(current.copyWith(isLoadingMore: true, clearActionError: true));

    final oldest = current.messages.first;
    final result = await getMessagesUseCase(
      _contractId,
      before: oldest.createdAt,
      size: pageSize,
    );
    // Live messages may have arrived while waiting, so continue from the
    // latest state.
    final latest = state;
    if (latest is! ChatLoaded) {
      return;
    }
    result.fold(
      (failure) =>
          emit(latest.copyWith(isLoadingMore: false, actionError: failure)),
      (older) => emit(latest.copyWith(
        messages: _mergeAppend(latest.messages, _ascending(older)),
        hasMore: older.length >= pageSize,
        isLoadingMore: false,
      )),
    );
  }

  Future<void> _onSubmitted(
    ChatMessageSubmitted event,
    Emitter<ChatState> emit,
  ) async {
    final current = state;
    if (current is! ChatLoaded) {
      return;
    }
    emit(current.copyWith(isSending: true, clearActionError: true));

    final result = await sendMessageUseCase(SendChatMessageParams(
      contractId: _contractId,
      body: event.body,
      files: event.files,
    ));
    final latest = state;
    if (latest is! ChatLoaded) {
      return;
    }
    result.fold(
      (failure) =>
          emit(latest.copyWith(isSending: false, actionError: failure)),
      (message) => emit(latest.copyWith(
        messages: _mergeAppend(latest.messages, [message]),
        isSending: false,
      )),
    );
  }

  Future<void> _onSseReceived(
    ChatSseReceived event,
    Emitter<ChatState> emit,
  ) async {
    if (event.event.type == SseEventType.reconnected) {
      await _mergeNewestPage(emit);
      return;
    }
    if (event.event.type != SseEventType.chatMessage) {
      return;
    }
    final current = state;
    if (current is! ChatLoaded) {
      return;
    }

    final payload = event.event.payload;
    final messageId = (payload['messageId'] ?? payload['id'] ?? '').toString();
    if (messageId.isEmpty ||
        current.messages.any((message) => message.id == messageId)) {
      return;
    }

    final attachmentCount = _intFrom(payload['attachmentCount']);
    if (attachmentCount > 0) {
      // The push payload omits attachment URLs, so refetch.
      await _mergeNewestPage(emit);
    } else {
      final message = ChatMessageModel.fromSsePayload(payload);
      emit(current.copyWith(
        messages: _mergeAppend(current.messages, [message]),
      ));
    }
    _markReadSilently();
  }

  /// Refetches the newest page and adds any message we don't already have.
  Future<void> _mergeNewestPage(Emitter<ChatState> emit) async {
    final result = await getMessagesUseCase(_contractId, size: pageSize);
    result.fold((_) {}, (latest) {
      final current = state;
      if (current is ChatLoaded) {
        emit(current.copyWith(
          messages: _mergeAppend(current.messages, _ascending(latest)),
        ));
      }
    });
  }

  Future<void> _onMarkRead(
    ChatMarkReadRequested event,
    Emitter<ChatState> emit,
  ) async {
    await markReadUseCase(_contractId);
  }

  void _markReadSilently() {
    if (_contractId.isNotEmpty) {
      markReadUseCase(_contractId);
    }
  }

  /// Server returns newest-first; the UI wants oldest-first.
  List<ChatMessageEntity> _ascending(List<ChatMessageEntity> newestFirst) {
    return newestFirst.reversed.toList(growable: false);
  }

  /// Appends [incoming] (already oldest-first) to [existing], skipping ids that
  /// are already present, then keeps everything ordered by createdAt.
  List<ChatMessageEntity> _mergeAppend(
    List<ChatMessageEntity> existing,
    List<ChatMessageEntity> incoming,
  ) {
    final ids = existing.map((message) => message.id).toSet();
    final merged = [
      ...existing,
      ...incoming.where((message) => !ids.contains(message.id)),
    ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return merged;
  }

  int _intFrom(Object? value) {
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  @override
  Future<void> close() async {
    await _sseSubscription?.cancel();
    await sseClient.dispose();
    return super.close();
  }
}
