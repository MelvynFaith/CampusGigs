import 'package:campusgigs_mobile/core/error/failures.dart';
import 'package:campusgigs_mobile/features/task/data/datasources/task_local_datasource.dart';
import 'package:campusgigs_mobile/features/task/data/datasources/task_remote_datasource.dart';
import 'package:campusgigs_mobile/features/task/data/models/task_model.dart';
import 'package:campusgigs_mobile/features/task/data/repositories/task_repository_impl.dart';
import 'package:campusgigs_mobile/features/task/domain/entities/task_entity.dart';
import 'package:campusgigs_mobile/features/task/domain/repositories/task_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class _MockTaskRemoteDataSource extends Mock
    implements TaskRemoteDataSource {}

final class _MockTaskLocalDataSource extends Mock
    implements TaskLocalDataSource {}

void main() {
  group('TaskRepositoryImpl', () {
    late _MockTaskRemoteDataSource remoteDataSource;
    late _MockTaskLocalDataSource localDataSource;
    late TaskRepositoryImpl repository;

    setUp(() {
      remoteDataSource = _MockTaskRemoteDataSource();
      localDataSource = _MockTaskLocalDataSource();
      repository = TaskRepositoryImpl(
        remoteDataSource: remoteDataSource,
        localDataSource: localDataSource,
      );
    });

    test('getOpenTasks_whenCacheFresh_thenReturnsCacheWithoutRemote', () async {
      final cached = [_taskModel('cached')];
      when(localDataSource.getCachedTasks).thenAnswer((_) async => cached);
      when(localDataSource.isCacheStale).thenAnswer((_) async => false);

      final result = await repository.getOpenTasks();

      expect(
        result,
        right<Failure, TaskPage>(
          TaskPage(tasks: cached, page: 0, isLast: true),
        ),
      );
      verifyNever(() => remoteDataSource.getOpenTasks());
    });

    test('getOpenTasks_whenCacheStale_thenFetchesRemoteAndCaches', () async {
      final cached = [_taskModel('cached')];
      final remote = [_taskModel('remote')];
      when(localDataSource.getCachedTasks).thenAnswer((_) async => cached);
      when(localDataSource.isCacheStale).thenAnswer((_) async => true);
      when(() => remoteDataSource.getOpenTasks(
            page: 0,
            category: null,
            search: null,
            sort: TaskSort.latest,
          )).thenAnswer((_) async => (tasks: remote, isLast: true));
      when(() => localDataSource.cacheTasks(remote)).thenAnswer((_) async {});

      final result = await repository.getOpenTasks();

      expect(
        result,
        right<Failure, TaskPage>(
          TaskPage(tasks: remote, page: 0, isLast: true),
        ),
      );
      verify(() => localDataSource.cacheTasks(remote)).called(1);
    });

    test('getTaskDetail_whenDioFails_thenReturnsFailure', () async {
      when(() => remoteDataSource.getTaskDetail('missing')).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/tasks/missing'),
          error: const NotFoundFailure('missing'),
        ),
      );

      final result = await repository.getTaskDetail('missing');

      expect(result.isLeft(), isTrue);
    });
  });
}

TaskModel _taskModel(String id) {
  return TaskModel(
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
  );
}
