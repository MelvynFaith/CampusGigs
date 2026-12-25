import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/sse_client.dart';
import '../../application/usecases/get_notification_unread_count_usecase.dart';
import '../../application/usecases/get_notifications_usecase.dart';
import '../../application/usecases/mark_all_notifications_read_usecase.dart';
import '../../application/usecases/mark_notification_read_usecase.dart';
import '../../data/models/notification_model.dart';
import '../../domain/entities/notification_entity.dart';
import 'notification_event.dart';
import 'notification_state.dart';

final class NotificationBloc
    extends Bloc<NotificationEvent, NotificationState> {
  static const int pageSize = 30;

  final GetNotificationsUseCase getNotificationsUseCase;
  final GetNotificationUnreadCountUseCase getUnreadCountUseCase;
  final MarkNotificationReadUseCase markReadUseCase;
  final MarkAllNotificationsReadUseCase markAllReadUseCase;

  /// A dedicated SSE connection so the per-user notification stream never
  /// clobbers the shared task-feed [SseClient] singleton.
  final SseClient sseClient;

  bool _started = false;
  StreamSubscription<SseEvent>? _sseSubscription;

  NotificationBloc({
    required this.getNotificationsUseCase,
    required this.getUnreadCountUseCase,
    required this.markReadUseCase,
    required this.markAllReadUseCase,
    required this.sseClient,
  }) : super(const NotificationState()) {
    on<NotificationStarted>(_onStarted);
    on<NotificationRefreshRequested>(_onRefresh);
    on<NotificationLoadMoreRequested>(_onLoadMore);
    on<NotificationSseReceived>(_onSseReceived);
    on<NotificationMarkReadRequested>(_onMarkRead);
    on<NotificationMarkAllReadRequested>(_onMarkAllRead);
  }

  Future<void> _onStarted(
    NotificationStarted event,
    Emitter<NotificationState> emit,
  ) async {
    if (_started) {
      // Already live; just resync without reopening the stream.
      await _loadFirstPage(emit);
      return;
    }
    _started = true;
    await _loadFirstPage(emit);

    await _sseSubscription?.cancel();
    _sseSubscription = sseClient.stream
        .listen((sseEvent) => add(NotificationSseReceived(sseEvent)));
    sseClient.connectNotifications();
  }

  Future<void> _onRefresh(
    NotificationRefreshRequested event,
    Emitter<NotificationState> emit,
  ) async {
    await _loadFirstPage(emit);
  }

  Future<void> _loadFirstPage(Emitter<NotificationState> emit) async {
    if (state.status == NotificationStatus.initial) {
      emit(state.copyWith(status: NotificationStatus.loading));
    }
    final result = await getNotificationsUseCase(size: pageSize);
    await result.fold(
      (failure) async => emit(state.copyWith(
        status: NotificationStatus.failure,
        failure: failure,
      )),
      (notifications) async {
        emit(state.copyWith(
          status: NotificationStatus.loaded,
          notifications: notifications,
          hasMore: notifications.length >= pageSize,
          clearFailure: true,
        ));
        await _refreshUnread(emit);
      },
    );
  }

  Future<void> _onLoadMore(
    NotificationLoadMoreRequested event,
    Emitter<NotificationState> emit,
  ) async {
    if (state.status != NotificationStatus.loaded ||
        state.isLoadingMore ||
        !state.hasMore ||
        state.notifications.isEmpty) {
      return;
    }
    emit(state.copyWith(isLoadingMore: true));

    final oldest = state.notifications.last;
    final result = await getNotificationsUseCase(
      before: oldest.createdAt,
      size: pageSize,
    );
    result.fold(
      (failure) =>
          emit(state.copyWith(isLoadingMore: false, failure: failure)),
      (older) => emit(state.copyWith(
        notifications: _appendUnique(state.notifications, older),
        hasMore: older.length >= pageSize,
        isLoadingMore: false,
      )),
    );
  }

  Future<void> _onSseReceived(
    NotificationSseReceived event,
    Emitter<NotificationState> emit,
  ) async {
    if (event.event.type == SseEventType.reconnected) {
      await _loadFirstPage(emit);
      return;
    }
    if (event.event.type != SseEventType.notification) {
      return;
    }
    final incoming = NotificationModel.fromSsePayload(event.event.payload);
    if (incoming.id.isEmpty) {
      return;
    }
    emit(state.copyWith(notifications: _upsertTop(state.notifications, incoming)));
    await _refreshUnread(emit);
  }

  Future<void> _onMarkRead(
    NotificationMarkReadRequested event,
    Emitter<NotificationState> emit,
  ) async {
    final result = await markReadUseCase(event.notificationId);
    result.fold(
      (failure) => emit(state.copyWith(failure: failure)),
      (_) {
        emit(state.copyWith(
          notifications: _withRead(state.notifications, event.notificationId),
        ));
      },
    );
    await _refreshUnread(emit);
  }

  Future<void> _onMarkAllRead(
    NotificationMarkAllReadRequested event,
    Emitter<NotificationState> emit,
  ) async {
    final result = await markAllReadUseCase();
    result.fold(
      (failure) => emit(state.copyWith(failure: failure)),
      (_) => emit(state.copyWith(
        notifications: state.notifications
            .map(_asRead)
            .toList(growable: false),
        unreadCount: 0,
      )),
    );
  }

  Future<void> _refreshUnread(Emitter<NotificationState> emit) async {
    final result = await getUnreadCountUseCase();
    result.fold(
      (_) {},
      (count) => emit(state.copyWith(unreadCount: count)),
    );
  }

  List<NotificationEntity> _appendUnique(
    List<NotificationEntity> existing,
    List<NotificationEntity> incoming,
  ) {
    final ids = existing.map((n) => n.id).toSet();
    return [
      ...existing,
      ...incoming.where((n) => !ids.contains(n.id)),
    ];
  }

  /// Inserts [incoming] at the top, replacing any existing entry with the same
  /// id (covers the collapsed chat notification, whose id is reused).
  List<NotificationEntity> _upsertTop(
    List<NotificationEntity> existing,
    NotificationEntity incoming,
  ) {
    return [
      incoming,
      ...existing.where((n) => n.id != incoming.id),
    ];
  }

  List<NotificationEntity> _withRead(
    List<NotificationEntity> existing,
    String id,
  ) {
    return existing
        .map((n) => n.id == id ? _asRead(n) : n)
        .toList(growable: false);
  }

  NotificationEntity _asRead(NotificationEntity n) {
    if (n.read) {
      return n;
    }
    return NotificationEntity(
      id: n.id,
      type: n.type,
      title: n.title,
      body: n.body,
      referenceType: n.referenceType,
      referenceId: n.referenceId,
      taskId: n.taskId,
      read: true,
      createdAt: n.createdAt,
    );
  }

  @override
  Future<void> close() async {
    await _sseSubscription?.cancel();
    await sseClient.dispose();
    return super.close();
  }
}
