import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/task_entity.dart';
import '../../domain/repositories/task_repository.dart';
import '../datasources/task_local_datasource.dart';
import '../datasources/task_remote_datasource.dart';

final class TaskRepositoryImpl implements TaskRepository {
  final TaskRemoteDataSource remoteDataSource;
  final TaskLocalDataSource localDataSource;

  const TaskRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, TaskPage>> getOpenTasks({
    int page = 0,
    String? category,
    String? search,
    TaskSort sort = TaskSort.latest,
    bool forceRefresh = false,
  }) async {
    // Only the unfiltered first page is cached for offline use; filtered or
    // deeper pages always hit the network.
    final isDefaultFeed = page == 0 &&
        (category == null || category.isEmpty) &&
        (search == null || search.isEmpty) &&
        sort == TaskSort.latest;

    try {
      if (isDefaultFeed && !forceRefresh) {
        final cached = await localDataSource.getCachedTasks();
        final stale = await localDataSource.isCacheStale();
        if (cached != null && cached.isNotEmpty && !stale) {
          return right(_cachedPage(cached));
        }
      }

      final result = await remoteDataSource.getOpenTasks(
        page: page,
        category: category,
        search: search,
        sort: sort,
      );
      if (isDefaultFeed) {
        await localDataSource.cacheTasks(result.tasks);
      }
      return right(
        TaskPage(tasks: result.tasks, page: page, isLast: result.isLast),
      );
    } on DioException catch (error) {
      final fallback = await _offlineFallback(isDefaultFeed);
      return fallback ?? left(_failureFrom(error));
    } on Object catch (e) {
      final fallback = await _offlineFallback(isDefaultFeed);
      return fallback ?? left(CacheFailure('Unable to load task feed: $e'));
    }
  }

  Future<Either<Failure, TaskPage>?> _offlineFallback(bool isDefaultFeed) async {
    if (!isDefaultFeed) {
      return null;
    }
    final cached = await localDataSource.getCachedTasks();
    if (cached != null && cached.isNotEmpty) {
      return right(_cachedPage(cached));
    }
    return null;
  }

  TaskPage _cachedPage(List<TaskEntity> cached) {
    // The cache holds at most one page, so treat a short list as the last page.
    return TaskPage(tasks: cached, page: 0, isLast: cached.length < 20);
  }

  @override
  Future<Either<Failure, TaskEntity>> getTaskDetail(String taskId) async {
    try {
      return right(await remoteDataSource.getTaskDetail(taskId));
    } on DioException catch (error) {
      return left(_failureFrom(error));
    }
  }

  @override
  Future<Either<Failure, TaskEntity>> createTask(
      CreateTaskParams params) async {
    try {
      final task = await remoteDataSource.createTask(params);
      final cached = await localDataSource.getCachedTasks() ?? const [];
      await localDataSource.cacheTasks([task, ...cached]);
      return right(task);
    } on DioException catch (error) {
      return left(_failureFrom(error));
    }
  }

  @override
  Future<Either<Failure, List<TaskEntity>>> getMyTasks() {
    return _guard(remoteDataSource.getMyTasks);
  }

  @override
  Future<Either<Failure, Unit>> selectBid({
    required String taskId,
    required String bidId,
  }) {
    return _guard(() async {
      await remoteDataSource.selectBid(taskId: taskId, bidId: bidId);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> cancelTask(String taskId) {
    return _guard(() async {
      await remoteDataSource.cancelTask(taskId);
      return unit;
    });
  }

  @override
  Future<Either<Failure, String>> getContractId(String taskId) {
    return _guard(() => remoteDataSource.getContractId(taskId));
  }

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() request) async {
    try {
      return right(await request());
    } on DioException catch (error) {
      return left(_failureFrom(error));
    }
  }

  Failure _failureFrom(DioException error) {
    final mapped = error.error;
    if (mapped is Failure) {
      return mapped;
    }

    final message = error.message ?? 'Task request failed';
    final statusCode = error.response?.statusCode;
    if (statusCode == null) {
      return NetworkFailure(message);
    }

    return switch (statusCode) {
      400 || 422 => ValidationFailure(message, const {}),
      401 || 403 => UnauthorizedFailure(message),
      404 => NotFoundFailure(message),
      >= 500 => ServerFailure(message, 'SERVER_ERROR'),
      _ => NetworkFailure(message),
    };
  }
}
