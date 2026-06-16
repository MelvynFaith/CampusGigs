import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/task_entity.dart';
import '../../domain/repositories/task_repository.dart';

final class CreateTaskUseCase {
  final TaskRepository repository;

  const CreateTaskUseCase(this.repository);

  Future<Either<Failure, TaskEntity>> call(CreateTaskParams params) {
    return repository.createTask(params);
  }
}
