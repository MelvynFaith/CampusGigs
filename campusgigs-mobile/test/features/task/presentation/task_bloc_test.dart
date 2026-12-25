import 'package:campusgigs_mobile/core/network/sse_client.dart';
import 'package:campusgigs_mobile/features/bid/domain/entities/bid_entity.dart';
import 'package:campusgigs_mobile/features/task/application/usecases/create_task_usecase.dart';
import 'package:campusgigs_mobile/features/task/application/usecases/get_open_tasks_usecase.dart';
import 'package:campusgigs_mobile/features/task/application/usecases/get_task_detail_usecase.dart';
import 'package:campusgigs_mobile/features/task/domain/entities/task_entity.dart';
import 'package:campusgigs_mobile/features/task/domain/repositories/task_repository.dart';
import 'package:campusgigs_mobile/features/task/presentation/bloc/task_bloc.dart';
import 'package:campusgigs_mobile/features/task/presentation/bloc/task_event.dart';
import 'package:campusgigs_mobile/features/task/presentation/bloc/task_state.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class _MockTaskRepository extends Mock implements TaskRepository {}

void main() {
  group('TaskBloc', () {
    late _MockTaskRepository repository;
    late TaskBloc bloc;

    setUp(() {
      repository = _MockTaskRepository();
      bloc = TaskBloc(
        getOpenTasksUseCase: GetOpenTasksUseCase(repository),
        getTaskDetailUseCase: GetTaskDetailUseCase(repository),
        createTaskUseCase: CreateTaskUseCase(repository),
        sseClient: SseClient(Dio()),
      );
    });

    tearDown(() async {
      await bloc.close();
    });

    test('detail_whenSseBidArrives_thenAppendsRankedBid', () async {
      final task = _task();
      when(() => repository.getTaskDetail('task-1'))
          .thenAnswer((_) async => right(task));

      final states = expectLater(
        bloc.stream,
        emitsInOrder([
          const TaskLoading(),
          TaskDetailSuccess(task),
          isA<TaskDetailSuccess>().having(
            (state) => state.task.bids.single.id,
            'bid id',
            'bid-1',
          ),
        ]),
      );

      bloc.add(const TaskDetailLoadRequested('task-1'));
      await Future<void>.delayed(Duration.zero);
      bloc.add(
        const TaskSseEventReceived(
          SseEvent(
            type: SseEventType.bidSubmitted,
            payload: {
              'bidId': 'bid-1',
              'freelancerId': 'freelancer-1',
              'freelancerName': 'Freelancer',
              'amount': 80,
              'scorePreview': 0.9,
              'proposalPreview': 'I can do it',
            },
          ),
        ),
      );

      await states;
    });

    test('feed_whenNextPageRequested_thenAppendsSecondPageAndStops', () async {
      final page0 = TaskPage(
        tasks: [_task(id: 't1')],
        page: 0,
        isLast: false,
      );
      final page1 = TaskPage(
        tasks: [_task(id: 't2')],
        page: 1,
        isLast: true,
      );
      when(() => repository.getOpenTasks(
            page: 0,
            category: null,
            search: null,
            sort: TaskSort.latest,
            forceRefresh: true,
          )).thenAnswer((_) async => right(page0));
      when(() => repository.getOpenTasks(
            page: 1,
            category: null,
            search: null,
            sort: TaskSort.latest,
            forceRefresh: false,
          )).thenAnswer((_) async => right(page1));

      bloc.add(const TaskFeedLoadRequested(forceRefresh: true));
      await bloc.stream.firstWhere((state) => state is TaskFeedSuccess);
      bloc.add(const TaskFeedNextPageRequested());

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<TaskFeedSuccess>()
              .having((state) => state.tasks.length, 'task count', 2)
              .having((state) => state.page, 'page', 1)
              .having((state) => state.isLastPage, 'isLastPage', true)
              .having((state) => state.isLoadingMore, 'isLoadingMore', false),
        ),
      );
    });
  });
}

TaskEntity _task({String id = 'task-1'}) {
  return TaskEntity(
    id: id,
    title: 'Design poster',
    description: 'Need a campus event poster',
    category: 'Design',
    budget: 100,
    status: TaskStatus.open,
    clientId: 'client-1',
    clientName: 'Client',
    clientReputation: 4.5,
    maxRevisions: 3,
    createdAt: DateTime(2026),
    deadline: DateTime.now(),
    bids: const <BidEntity>[],
  );
}
