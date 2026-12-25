import 'package:equatable/equatable.dart';

import '../../../../core/network/sse_client.dart';

sealed class NotificationEvent extends Equatable {
  const NotificationEvent();

  @override
  List<Object?> get props => [];
}

/// Loads the first page, opens the per-user SSE stream and refreshes the unread
/// count. Idempotent: re-dispatching only refreshes (keeps the live stream).
final class NotificationStarted extends NotificationEvent {
  const NotificationStarted();
}

/// The user signed out: closes the stream and forgets their notifications.
final class NotificationStopped extends NotificationEvent {
  const NotificationStopped();
}

final class NotificationRefreshRequested extends NotificationEvent {
  const NotificationRefreshRequested();
}

final class NotificationLoadMoreRequested extends NotificationEvent {
  const NotificationLoadMoreRequested();
}

final class NotificationSseReceived extends NotificationEvent {
  final SseEvent event;

  const NotificationSseReceived(this.event);

  @override
  List<Object?> get props => [event.type, event.payload];
}

final class NotificationMarkReadRequested extends NotificationEvent {
  final String notificationId;

  const NotificationMarkReadRequested(this.notificationId);

  @override
  List<Object?> get props => [notificationId];
}

final class NotificationMarkAllReadRequested extends NotificationEvent {
  const NotificationMarkAllReadRequested();
}
