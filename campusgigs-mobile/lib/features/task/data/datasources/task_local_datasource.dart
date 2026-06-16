import 'package:hive_flutter/hive_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../models/task_model.dart';

abstract interface class TaskLocalDataSource {
  Future<List<TaskModel>?> getCachedTasks();
  Future<void> cacheTasks(List<TaskModel> tasks);
  Future<bool> isCacheStale();
}

final class TaskLocalDataSourceImpl implements TaskLocalDataSource {
  Future<Box<dynamic>> _box() {
    return Hive.openBox<dynamic>(AppConstants.taskFeedBox);
  }

  @override
  Future<List<TaskModel>?> getCachedTasks() async {
    final box = await _box();
    final rawTasks = box.get(AppConstants.cachedTasksKey);
    if (rawTasks is! List) {
      return null;
    }

    return rawTasks
        .whereType<Map>()
        .map((task) => TaskModel.fromJson(Map<String, dynamic>.from(task)))
        .toList(growable: false);
  }

  @override
  Future<void> cacheTasks(List<TaskModel> tasks) async {
    final box = await _box();
    await box.put(
      AppConstants.cachedTasksKey,
      tasks.map((task) => task.toJson()).toList(),
    );
    await box.put('cached_at', DateTime.now().toIso8601String());
  }

  @override
  Future<bool> isCacheStale() async {
    final box = await _box();
    final cachedAt = DateTime.tryParse((box.get('cached_at') ?? '').toString());
    if (cachedAt == null) {
      return true;
    }

    return DateTime.now().difference(cachedAt) >
        const Duration(minutes: AppConstants.cacheTtlMinutes);
  }
}
