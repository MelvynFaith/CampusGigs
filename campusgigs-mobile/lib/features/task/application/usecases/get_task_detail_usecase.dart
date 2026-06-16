import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/task_entity.dart';
import '../../domain/repositories/task_repository.dart';

final class GetTaskDetailUseCase {
  final TaskRepository repository;

  const GetTaskDetailUseCase(this.repository);

  Future<Either<Failure, TaskEntity>> call(String taskId) {
    return repository.getTaskDetail(taskId);
  }
}
