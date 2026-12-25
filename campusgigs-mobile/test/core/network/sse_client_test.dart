import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:campusgigs_mobile/core/network/sse_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  group('SseClient', () {
    late SseClient client;
    late FakeAdapter api;
    late List<SseEvent> events;

    void setUpClient(Future<ResponseBody> Function(int call) respond) {
      api = FakeAdapter((_) => respond(api.requests.length));
      client = SseClient(
        Dio()..httpClientAdapter = api,
        retryDelay: (_) => Duration.zero,
      );
      events = [];
      client.stream.listen(events.add);
    }

    tearDown(() => client.dispose());

    ResponseBody streamOf(Stream<String> chunks) {
      return ResponseBody(
        chunks.map((chunk) => Uint8List.fromList(utf8.encode(chunk))),
        200,
      );
    }

    test('parses events that arrive in pieces and skips comments', () async {
      final open = StreamController<String>();
      setUpClient((_) async => streamOf(open.stream));
      client.connect('task-1');

      open
        ..add(':connected\n\nevent:chat-mess')
        ..add('age\ndata:{"messageId":')
        ..add('"m1"}\n\nevent:other\ndata:not json\n\n');
      await pumpEventQueue();

      expect(api.requests.single.path, '/api/v1/tasks/task-1/stream');
      expect(events.map((e) => e.type), [
        SseEventType.chatMessage,
        SseEventType.unknown,
      ]);
      expect(events.first.payload, {'messageId': 'm1'});
      await open.close();
    });

    test('reconnects after the server closes or fails', () async {
      final open = StreamController<String>();
      setUpClient((call) async {
        return switch (call) {
          1 => streamOf(const Stream.empty()),
          2 => jsonBody(500),
          _ => streamOf(open.stream),
        };
      });
      client.connectNotifications();
      await pumpEventQueue(times: 200);

      expect(api.requests, hasLength(3));
      expect(events.single.type, SseEventType.reconnected);
      await open.close();
    });

    test('stops when access is denied or after disconnect', () async {
      setUpClient((_) async => jsonBody(403));
      client.connect('task-1');
      await pumpEventQueue(times: 200);
      expect(api.requests, hasLength(1));

      final open = StreamController<String>();
      setUpClient((_) async => streamOf(open.stream));
      client.connect('task-1');
      await pumpEventQueue();
      client.disconnect();
      open.add('event:notification\ndata:{}\n\n');
      await pumpEventQueue(times: 200);

      expect(api.requests, hasLength(1));
      expect(events, isEmpty);
      unawaited(open.close());
    });
  });
}
