import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../entities/task_entity.dart';

/// Sort options for the task feed. [apiValue] is the Spring `sort` query value.
/// Uses camelCase entity property names: the backend feed query is JPQL, so
/// Spring resolves these tokens as `Task` entity properties in `ORDER BY`.
enum TaskSort {
  latest('createdAt,desc'),
  budgetHighToLow('budgetMin,desc'),
  budgetLowToHigh('budgetMin,asc');

  const TaskSort(this.apiValue);

  final String apiValue;
}

/// One page of feed results plus the cursor needed for infinite scroll.
final class TaskPage extends Equatable {
  final List<TaskEntity> tasks;
  final int page;
  final bool isLast;

  const TaskPage({
    required this.tasks,
    required this.page,
    required this.isLast,
  });

  @override
  List<Object?> get props => [tasks, page, isLast];
}

abstract interface class TaskRepository {
  Future<Either<Failure, TaskPage>> getOpenTasks({
    int page = 0,
    String? category,
    String? search,
    TaskSort sort = TaskSort.latest,
    bool forceRefresh = false,
  });

  Future<Either<Failure, TaskEntity>> getTaskDetail(String taskId);

  Future<Either<Failure, TaskEntity>> createTask(CreateTaskParams params);

  /// Every task the signed-in client posted.
  Future<Either<Failure, List<TaskEntity>>> getMyTasks();

  Future<Either<Failure, Unit>> selectBid({
    required String taskId,
    required String bidId,
  });

  Future<Either<Failure, Unit>> cancelTask(String taskId);

  Future<Either<Failure, String>> getContractId(String taskId);
}

final class CreateTaskParams {
  final String title;
  final String description;
  final String category;
  final double budgetMin;
  final double budgetMax;
  final int maxRevisions;
  final bool milestoneBased;
  final List<MilestoneDraft> milestones;
  final DateTime deadline;

  const CreateTaskParams({
    required this.title,
    required this.description,
    required this.category,
    required this.budgetMin,
    required this.budgetMax,
    required this.maxRevisions,
    required this.milestoneBased,
    required this.milestones,
    required this.deadline,
  });

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'category': category,
      'budgetMin': budgetMin,
      'budgetMax': budgetMax,
      'maxRevisions': maxRevisions,
      'isMilestoneBased': milestoneBased,
      'milestones': milestones.map((m) => m.toJson()).toList(),
      'deadline': deadline.toUtc().toIso8601String(),
    };
  }
}
