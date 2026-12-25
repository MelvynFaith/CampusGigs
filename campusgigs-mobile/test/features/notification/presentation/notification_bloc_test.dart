import 'dart:async';

import 'package:campusgigs_mobile/core/error/failures.dart';
import 'package:campusgigs_mobile/core/network/sse_client.dart';
import 'package:campusgigs_mobile/features/notification/application/usecases/get_notification_unread_count_usecase.dart';
import 'package:campusgigs_mobile/features/notification/application/usecases/get_notifications_usecase.dart';
import 'package:campusgigs_mobile/features/notification/application/usecases/mark_all_notifications_read_usecase.dart';
import 'package:campusgigs_mobile/features/notification/application/usecases/mark_notification_read_usecase.dart';
import 'package:campusgigs_mobile/features/notification/domain/entities/notification_entity.dart';
import 'package:campusgigs_mobile/features/notification/domain/repositories/notification_repository.dart';
import 'package:campusgigs_mobile/features/notification/presentation/bloc/notification_bloc.dart';
import 'package:campusgigs_mobile/features/notification/presentation/bloc/notification_event.dart';
import 'package:campusgigs_mobile/features/notification/presentation/bloc/notification_state.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../core/network/fakes.dart';

final class _MockRepository extends Mock implements NotificationRepository {}

void main() {
  group('NotificationBloc', () {
    late _MockRepository repository;
    late FakeAdapter api;
    late NotificationBloc bloc;

    setUp(() {
      repository = _MockRepository();
      when(() => repository.unreadCount())
          .thenAnswer((_) async => right(1));
      api = FakeAdapter((_) async => jsonBody(403));
      bloc = NotificationBloc(
        getNotificationsUseCase: GetNotificationsUseCase(repository),
        getUnreadCountUseCase: GetNotificationUnreadCountUseCase(repository),
        markReadUseCase: MarkNotificationReadUseCase(repository),
        markAllReadUseCase: MarkAllNotificationsReadUseCase(repository),
        sseClient: SseClient(Dio()..httpClientAdapter = api),
      );
    });

    tearDown(() => bloc.close());

    void answerWith(Future<List<NotificationEntity>> notifications) {
      when(
        () => repository.getNotifications(
          before: any(named: 'before'),
          size: any(named: 'size'),
        ),
      ).thenAnswer(
        (_) async =>
            right<Failure, List<NotificationEntity>>(await notifications),
      );
    }

    test('stop_forgetsTheUserAndAllowsTheNextOneToStart', () async {
      answerWith(Future.value([_notification]));
      bloc.add(const NotificationStarted());
      await pumpEventQueue();
      expect(bloc.state.notifications, hasLength(1));

      bloc.add(const NotificationStopped());
      await pumpEventQueue();
      expect(bloc.state, const NotificationState());

      bloc.add(const NotificationStarted());
      await pumpEventQueue();
      expect(bloc.state.status, NotificationStatus.loaded);
      expect(api.requests, hasLength(2));
    });

    test('stop_whileLoading_dropsTheLateResponse', () async {
      final response = Completer<List<NotificationEntity>>();
      answerWith(response.future);
      bloc.add(const NotificationStarted());
      await pumpEventQueue();
      bloc.add(const NotificationStopped());
      await pumpEventQueue();

      response.complete([_notification]);
      await pumpEventQueue();

      expect(bloc.state, const NotificationState());
      expect(api.requests, isEmpty);
    });
  });
}

final _notification = NotificationEntity(
  id: 'n1',
  type: 'BID',
  title: 'New bid',
  body: 'body',
  referenceType: null,
  referenceId: null,
  taskId: null,
  read: false,
  createdAt: DateTime(2030),
);
