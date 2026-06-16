import 'package:campusgigs_mobile/core/error/failures.dart';
import 'package:campusgigs_mobile/features/task/application/usecases/get_open_tasks_usecase.dart';
import 'package:campusgigs_mobile/features/task/domain/entities/task_entity.dart';
import 'package:campusgigs_mobile/features/task/domain/repositories/task_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class _MockTaskRepository extends Mock implements TaskRepository {}

void main() {
  group('GetOpenTasksUseCase', () {
    late _MockTaskRepository repository;
    late GetOpenTasksUseCase useCase;

    setUp(() {
      repository = _MockTaskRepository();
      useCase = GetOpenTasksUseCase(repository);
    });

    test('call_whenRepositorySucceeds_thenReturnsPage', () async {
      final page = TaskPage(tasks: [_task()], page: 0, isLast: true);
      when(() => repository.getOpenTasks(
            page: 0,
            category: null,
            search: null,
            sort: TaskSort.latest,
            forceRefresh: false,
          )).thenAnswer((_) async => right(page));

      final result = await useCase();

      expect(result, right<Failure, TaskPage>(page));
    });

    test('call_whenRepositoryFails_thenReturnsFailure', () async {
      const failure = NetworkFailure('offline');
      when(() => repository.getOpenTasks(
            page: 0,
            category: null,
            search: null,
            sort: TaskSort.latest,
            forceRefresh: true,
          )).thenAnswer((_) async => left(failure));

      final result = await useCase(forceRefresh: true);

      expect(result, left<Failure, TaskPage>(failure));
    });
  });
}

TaskEntity _task() {
  return TaskEntity(
    id: 'task-1',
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
