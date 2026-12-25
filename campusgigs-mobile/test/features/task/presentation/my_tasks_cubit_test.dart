import 'package:campusgigs_mobile/core/error/failures.dart';
import 'package:campusgigs_mobile/features/task/domain/entities/task_entity.dart';
import 'package:campusgigs_mobile/features/task/domain/repositories/task_repository.dart';
import 'package:campusgigs_mobile/features/task/presentation/bloc/my_tasks_cubit.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class _MockTaskRepository extends Mock implements TaskRepository {}

void main() {
  late _MockTaskRepository repository;
  late MyTasksCubit cubit;

  setUp(() {
    repository = _MockTaskRepository();
    cubit = MyTasksCubit(repository);
  });

  tearDown(() => cubit.close());

  test('filters, searches and sorts the loaded tasks', () async {
    when(() => repository.getMyTasks()).thenAnswer(
      (_) async => right([
        _task('Logo design', budget: 10),
        _task('Poster design', budget: 30),
        _task('Old design', budget: 20, status: TaskStatus.completed),
        _task('Essay', budget: 40),
      ]),
    );
    await cubit.load();

    cubit
      ..search('DESIGN')
      ..applyFilters(
        status: TaskStatusFilter.open,
        category: null,
        sort: TaskSort.budgetHighToLow,
      );

    expect(
      cubit.state.visibleTasks.map((task) => task.title),
      ['Poster design', 'Logo design'],
    );
  });

  test('shows one page at a time', () async {
    when(() => repository.getMyTasks()).thenAnswer(
      (_) async => right([for (var i = 0; i < 45; i++) _task('Task $i')]),
    );
    await cubit.load();

    expect(cubit.state.visibleTasks, hasLength(20));
    cubit
      ..showMore()
      ..showMore()
      ..showMore();
    expect(cubit.state.visibleTasks, hasLength(45));
    expect(cubit.state.canShowMore, isFalse);
  });

  test('keeps the list when a refresh fails', () async {
    when(() => repository.getMyTasks())
        .thenAnswer((_) async => right([_task('Task')]));
    await cubit.load();
    when(() => repository.getMyTasks())
        .thenAnswer((_) async => left(const NetworkFailure('offline')));
    await cubit.load();

    expect(cubit.state.tasks, hasLength(1));
    expect(cubit.state.failure, isA<NetworkFailure>());
  });
}

TaskEntity _task(
  String title, {
  double budget = 10,
  TaskStatus status = TaskStatus.open,
}) {
  return TaskEntity(
    id: title,
    title: title,
    description: '',
    category: 'Design',
    budget: budget,
    status: status,
    clientId: 'c',
    clientName: 'c',
    clientReputation: 1,
    maxRevisions: 1,
    createdAt: DateTime(2030),
    deadline: DateTime(2031),
  );
}
