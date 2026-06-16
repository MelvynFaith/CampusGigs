import 'dart:async';
import 'dart:convert';

import 'package:eventsource/eventsource.dart';

import '../constants/api_constants.dart';

enum SseEventType {
  bidSubmitted,
  taskStatusChanged,
  milestoneAccepted,
  chatMessage,
  notification,
  connectionFailure,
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

final class SseClient {
  static const int maxReconnectAttempts = 5;

  final StreamController<SseEvent> _controller =
      StreamController<SseEvent>.broadcast();

  EventSource? _eventSource;
  StreamSubscription<Event>? _subscription;
  String? _path;
  String? _jwt;
  bool _isDisconnecting = false;
  int _reconnectAttempts = 0;

  Stream<SseEvent> get stream => _controller.stream;

  Future<void> connect(String taskId, String jwt) async {
    await connectPath('/api/v1/tasks/$taskId/stream', jwt);
  }

  /// Connects to the per-user notification stream.
  Future<void> connectNotifications(String jwt) async {
    await connectPath('/api/v1/notifications/stream', jwt);
  }

  Future<void> connectPath(String path, String jwt) async {
    disconnect();
    _path = path;
    _jwt = jwt;
    _isDisconnecting = false;
    _reconnectAttempts = 0;
    await _openConnection();
  }

  void disconnect() {
    _isDisconnecting = true;
    _subscription?.cancel();
    _subscription = null;
    _eventSource?.client.close();
    _eventSource = null;
  }

  Future<void> dispose() async {
    disconnect();
    await _controller.close();
  }

  Future<void> _openConnection() async {
    final path = _path;
    final jwt = _jwt;
    if (path == null || jwt == null || _isDisconnecting) {
      return;
    }

    final url = Uri.parse(
      '$baseUrl$path?token=$jwt',
    );

    try {
      _eventSource = await EventSource.connect(url);
      _subscription = _eventSource!.listen(
        _handleEvent,
        onError: _handleError,
        onDone: _handleDone,
        cancelOnError: true,
      );
      _reconnectAttempts = 0;
    } on Object catch (error) {
      _handleError(error);
    }
  }

  void _handleEvent(Event event) {
    final type = _typeFrom(event.event);
    _controller.add(
      SseEvent(
        type: type,
        payload: _payloadFrom(event.data),
      ),
    );
  }

  void _handleError(Object error) {
    if (_isDisconnecting) {
      return;
    }

    unawaited(_reconnect());
  }

  void _handleDone() {
    if (_isDisconnecting) {
      return;
    }

    unawaited(_reconnect());
  }

  Future<void> _reconnect() async {
    if (_reconnectAttempts >= maxReconnectAttempts) {
      _controller.add(
        const SseEvent(
          type: SseEventType.connectionFailure,
          payload: {'message': 'SSE connection failed after 5 attempts'},
        ),
      );
      return;
    }

    final delay = _backoffDelay(_reconnectAttempts);
    _reconnectAttempts++;
    await Future<void>.delayed(delay);

    if (!_isDisconnecting) {
      await _openConnection();
    }
  }

  Duration _backoffDelay(int attemptIndex) {
    return switch (attemptIndex) {
      0 => const Duration(seconds: 3),
      1 => const Duration(seconds: 6),
      _ => const Duration(seconds: 12),
    };
  }

  SseEventType _typeFrom(String? eventName) {
    // Backend emits hyphenated event names (e.g. `bid-submitted`); the
    // underscore variants are kept for backward compatibility.
    return switch (eventName) {
      'bid-submitted' || 'bid_submitted' => SseEventType.bidSubmitted,
      'task-status' ||
      'task_status_changed' =>
        SseEventType.taskStatusChanged,
      'milestone-accepted' ||
      'milestone_accepted' =>
        SseEventType.milestoneAccepted,
      'chat-message' => SseEventType.chatMessage,
      'notification' => SseEventType.notification,
      _ => SseEventType.unknown,
    };
  }

  Map<String, dynamic> _payloadFrom(String? data) {
    if (data == null || data.isEmpty) {
      return const {};
    }

    final decoded = jsonDecode(data);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }

    return {'data': decoded};
  }
}
