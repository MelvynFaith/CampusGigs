import 'dart:async';

import 'package:campusgigs_mobile/core/error/failures.dart';
import 'package:campusgigs_mobile/core/network/sse_client.dart';
import 'package:campusgigs_mobile/features/chat/application/usecases/get_chat_messages_usecase.dart';
import 'package:campusgigs_mobile/features/chat/application/usecases/mark_chat_read_usecase.dart';
import 'package:campusgigs_mobile/features/chat/application/usecases/send_chat_message_usecase.dart';
import 'package:campusgigs_mobile/features/chat/domain/entities/chat_message_entity.dart';
import 'package:campusgigs_mobile/features/chat/domain/repositories/chat_repository.dart';
import 'package:campusgigs_mobile/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:campusgigs_mobile/features/chat/presentation/bloc/chat_event.dart';
import 'package:campusgigs_mobile/features/chat/presentation/bloc/chat_state.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class _MockChatRepository extends Mock implements ChatRepository {}

class _MockSseClient extends Mock implements SseClient {}

void main() {
  late _MockChatRepository repository;
  late StreamController<SseEvent> live;
  late ChatBloc bloc;

  List<String> ids() =>
      (bloc.state as ChatLoaded).messages.map((m) => m.id).toList();

  /// Answers the newest page, newest message first like the server does.
  void newestPage(List<ChatMessageEntity> messages) {
    when(() => repository.getMessages('c', size: ChatBloc.pageSize))
        .thenAnswer((_) async => right(messages));
  }

  Future<void> start() async {
    bloc.add(const ChatStarted(contractId: 'c', taskId: 't'));
    await pumpEventQueue();
  }

  void receive(int minute) => live.add(
        SseEvent(type: SseEventType.chatMessage, payload: {
          'messageId': 'm$minute',
          'contractId': 'c',
          'senderId': 'other',
          'senderUsername': 'other',
          'body': 'hi',
          'createdAt': _time(minute).toIso8601String(),
        }),
      );

  setUp(() {
    repository = _MockChatRepository();
    live = StreamController<SseEvent>.broadcast();
    final sse = _MockSseClient();
    when(() => sse.stream).thenAnswer((_) => live.stream);
    when(() => sse.connect(any())).thenAnswer((_) async {});
    when(sse.dispose).thenAnswer((_) async {});
    when(() => repository.markRead('c')).thenAnswer((_) async => right(unit));
    bloc = ChatBloc(
      getMessagesUseCase: GetChatMessagesUseCase(repository),
      sendMessageUseCase: SendChatMessageUseCase(repository),
      markReadUseCase: MarkChatReadUseCase(repository),
      sseClient: sse,
    );
  });

  tearDown(() async {
    await bloc.close();
    await live.close();
  });

  test('shows oldest first, marks read and adds live messages once', () async {
    newestPage([_message(2), _message(1)]);
    await start();
    expect(ids(), ['m1', 'm2']);
    verify(() => repository.markRead('c')).called(1);

    receive(3);
    receive(3);
    await pumpEventQueue();
    expect(ids(), ['m1', 'm2', 'm3']);
  });

  test('keeps a message that arrives while sending', () async {
    newestPage([_message(1)]);
    await start();
    final sending = Completer<Either<Failure, ChatMessageEntity>>();
    when(() => repository.sendMessage('c', body: 'yo', files: const []))
        .thenAnswer((_) => sending.future);

    bloc.add(const ChatMessageSubmitted(body: 'yo'));
    await pumpEventQueue();
    receive(2);
    await pumpEventQueue();
    sending.complete(right(_message(3)));
    await pumpEventQueue();

    expect(ids(), ['m1', 'm2', 'm3']);
    expect((bloc.state as ChatLoaded).isSending, isFalse);
  });

  test('keeps a message that arrives while loading older ones', () async {
    newestPage([
      for (var i = 0; i < ChatBloc.pageSize; i++) _message(30 - i),
    ]);
    await start();
    final older = Completer<Either<Failure, List<ChatMessageEntity>>>();
    when(
      () => repository.getMessages(
        'c',
        before: _time(11),
        size: ChatBloc.pageSize,
      ),
    ).thenAnswer((_) => older.future);

    bloc.add(const ChatLoadMoreRequested());
    await pumpEventQueue();
    receive(31);
    await pumpEventQueue();
    older.complete(right([_message(10)]));
    await pumpEventQueue();

    expect(ids().first, 'm10');
    expect(ids().last, 'm31');
    expect((bloc.state as ChatLoaded).hasMore, isFalse);
  });

  test('catches up after the live connection was lost', () async {
    newestPage([_message(1)]);
    await start();
    newestPage([_message(2), _message(1)]);
    live.add(const SseEvent(type: SseEventType.reconnected, payload: {}));
    await pumpEventQueue();

    expect(ids(), ['m1', 'm2']);
  });
}

DateTime _time(int minute) => DateTime.utc(2030, 1, 1, 10, minute);

ChatMessageEntity _message(int minute) {
  return ChatMessageEntity(
    id: 'm$minute',
    contractId: 'c',
    senderId: 'me',
    senderUsername: 'me',
    body: 'hi',
    attachments: const [],
    createdAt: _time(minute),
  );
}
