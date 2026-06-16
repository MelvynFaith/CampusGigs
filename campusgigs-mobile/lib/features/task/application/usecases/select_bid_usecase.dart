import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/task_entity.dart';
import '../../domain/repositories/task_repository.dart';

final class SelectBidParams extends Equatable {
  final String taskId;
  final String bidId;

  const SelectBidParams({
    required this.taskId,
    required this.bidId,
  });

  @override
  List<Object> get props => [taskId, bidId];
}

final class SelectBidUseCase {
  final TaskRepository repository;

  const SelectBidUseCase(this.repository);

  Future<Either<Failure, TaskEntity>> call(SelectBidParams params) {
    return repository.selectBid(taskId: params.taskId, bidId: params.bidId);
  }
}
