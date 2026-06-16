import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/repositories/task_repository.dart';

final class GetOpenTasksUseCase {
  final TaskRepository repository;

  const GetOpenTasksUseCase(this.repository);

  Future<Either<Failure, TaskPage>> call({
    int page = 0,
    String? category,
    String? search,
    TaskSort sort = TaskSort.latest,
    bool forceRefresh = false,
  }) {
    return repository.getOpenTasks(
      page: page,
      category: category,
      search: search,
      sort: sort,
      forceRefresh: forceRefresh,
    );
  }
}
