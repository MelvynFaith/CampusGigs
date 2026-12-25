import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../constants/api_constants.dart';

enum SseEventType {
  bidSubmitted,
  taskStatusChanged,
  milestoneAccepted,
  chatMessage,
  notification,

  /// The stream is back after a gap, so events may have been missed.
  reconnected,
  unknown,
}

final class SseEvent {
  final SseEventType type;
  final Map<String, dynamic> payload;

  const SseEvent({
    required this.type,
    required this.payload,
  });
}

/// Listens to one server-sent event stream and reopens it when it closes, which
/// the server does every few minutes. Runs on the app's [Dio], so an expired
/// token is refreshed like for any other request.
final class SseClient {
  /// Longer than the server keeps a stream open, so silence means it is dead.
  static const Duration _silenceLimit = Duration(seconds: 200);

  final Dio _dio;
  final Duration Function(int failures) _retryDelay;
  final StreamController<SseEvent> _controller =
      StreamController<SseEvent>.broadcast();

  CancelToken? _connection;

  SseClient(this._dio, {Duration Function(int failures)? retryDelay})
      : _retryDelay = retryDelay ?? _defaultRetryDelay;

  Stream<SseEvent> get stream => _controller.stream;

  void connect(String taskId) {
    _open('${ApiConstants.tasks}/$taskId/stream');
  }

  /// Connects to the per-user notification stream.
  void connectNotifications() {
    _open('${ApiConstants.notifications}/stream');
  }

  void disconnect() {
    _connection?.cancel();
    _connection = null;
  }

  Future<void> dispose() async {
    disconnect();
    await _controller.close();
  }

  void _open(String path) {
    disconnect();
    final connection = CancelToken();
    _connection = connection;
    unawaited(_run(path, connection));
  }

  Future<void> _run(String path, CancelToken connection) async {
    var failures = 0;
    var isFirstConnection = true;
    while (!connection.isCancelled) {
      try {
        final response = await _dio.get<ResponseBody>(
          path,
          cancelToken: connection,
          options: Options(
            responseType: ResponseType.stream,
            receiveTimeout: _silenceLimit,
            headers: const {'Accept': 'text/event-stream'},
          ),
        );
        failures = 0;
        if (!isFirstConnection) {
          _emit(
            connection,
            const SseEvent(type: SseEventType.reconnected, payload: {}),
          );
        }
        isFirstConnection = false;
        await _read(response.data!.stream, connection);
      } on DioException catch (error) {
        if (const [401, 403, 404].contains(error.response?.statusCode)) {
          return;
        }
        failures++;
      } on Object {
        failures++;
      }
      if (!connection.isCancelled) {
        await Future<void>.delayed(_retryDelay(failures));
      }
    }
  }

  /// Events are blocks of "event:" and "data:" lines ending with a blank line.
  Future<void> _read(Stream<List<int>> bytes, CancelToken connection) async {
    String? name;
    final data = <String>[];
    await for (final line
        in const LineSplitter().bind(utf8.decoder.bind(bytes))) {
      if (connection.isCancelled) {
        return;
      }
      if (line.isEmpty) {
        if (data.isNotEmpty) {
          _emit(
            connection,
            SseEvent(type: _typeFrom(name), payload: _payloadFrom(data)),
          );
        }
        name = null;
        data.clear();
      } else if (line.startsWith('event:')) {
        name = line.substring(6).trim();
      } else if (line.startsWith('data:')) {
        data.add(line.substring(5).trimLeft());
      }
    }
  }

  void _emit(CancelToken connection, SseEvent event) {
    if (!connection.isCancelled && !_controller.isClosed) {
      _controller.add(event);
    }
  }

  static Duration _defaultRetryDelay(int failures) {
    return switch (failures) {
      0 => const Duration(seconds: 1),
      1 => const Duration(seconds: 3),
      2 => const Duration(seconds: 10),
      _ => const Duration(seconds: 30),
    };
  }

  SseEventType _typeFrom(String? name) {
    return switch (name) {
      'bid-submitted' => SseEventType.bidSubmitted,
      'task-status' => SseEventType.taskStatusChanged,
      'milestone-accepted' => SseEventType.milestoneAccepted,
      'chat-message' => SseEventType.chatMessage,
      'notification' => SseEventType.notification,
      _ => SseEventType.unknown,
    };
  }

  Map<String, dynamic> _payloadFrom(List<String> data) {
    try {
      final decoded = jsonDecode(data.join('\n'));
      return decoded is Map<String, dynamic> ? decoded : {'data': decoded};
    } on FormatException {
      return const {};
    }
  }
}
