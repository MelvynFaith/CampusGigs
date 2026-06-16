import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/repositories/task_repository.dart';
import '../models/task_model.dart';

typedef TaskPageResult = ({List<TaskModel> tasks, bool isLast});

abstract interface class TaskRemoteDataSource {
  Future<TaskPageResult> getOpenTasks({
    int page = 0,
    int size = 20,
    String? category,
    String? search,
    TaskSort sort = TaskSort.latest,
  });
  Future<TaskModel> getTaskDetail(String taskId);
  Future<TaskModel> createTask(CreateTaskParams params);
  Future<TaskModel> selectBid({required String taskId, required String bidId});
  Future<TaskModel> cancelTask(String taskId);
}

final class TaskRemoteDataSourceImpl implements TaskRemoteDataSource {
  final DioClient dioClient;

  const TaskRemoteDataSourceImpl(this.dioClient);

  @override
  Future<TaskPageResult> getOpenTasks({
    int page = 0,
    int size = 20,
    String? category,
    String? search,
    TaskSort sort = TaskSort.latest,
  }) async {
    final response = await dioClient.get<Map<String, dynamic>>(
      ApiConstants.tasks,
      queryParameters: {
        'page': page,
        'size': size,
        'status': 'OPEN',
        'sort': sort.apiValue,
        if (category != null && category.isNotEmpty) 'category': category,
        if (search != null && search.isNotEmpty) 'search': search,
      },
    );
    final data = response.data?['data'];
    final list = data is Map ? data['content'] : (data is List ? data : null);
    final tasks = list is List
        ? list
            .whereType<Map<String, dynamic>>()
            .map(TaskModel.fromJson)
            .toList(growable: false)
        : const <TaskModel>[];

    return (tasks: tasks, isLast: _isLastPage(data, tasks.length, size));
  }

  bool _isLastPage(Object? data, int received, int size) {
    if (data is Map) {
      final last = data['last'];
      if (last is bool) {
        return last;
      }
      final totalPages = data['totalPages'];
      final number = data['number'];
      if (totalPages is num && number is num) {
        return number + 1 >= totalPages;
      }
    }
    // Non-paginated payload or missing metadata: a short page is the last one.
    return received < size;
  }

  @override
  Future<TaskModel> getTaskDetail(String taskId) async {
    final response = await dioClient.get<Map<String, dynamic>>(
      '${ApiConstants.tasks}/$taskId',
    );
    final data = _payload(response.data);
    final taskJson = data['task'] is Map<String, dynamic>
        ? data['task'] as Map<String, dynamic>
        : data;
    final bids = data['bids'];
    if (bids is List) {
      taskJson['bids'] = bids;
    }
    return TaskModel.fromJson(taskJson);
  }

  @override
  Future<TaskModel> createTask(CreateTaskParams params) async {
    final response = await dioClient.post<Map<String, dynamic>>(
      ApiConstants.tasks,
      data: params.toJson(),
    );
    return TaskModel.fromJson(_payload(response.data));
  }

  @override
  Future<TaskModel> selectBid({
    required String taskId,
    required String bidId,
  }) async {
    final response = await dioClient.post<Map<String, dynamic>>(
      '${ApiConstants.tasks}/$taskId/bids/$bidId/select',
    );
    return TaskModel.fromJson(_payload(response.data));
  }

  @override
  Future<TaskModel> cancelTask(String taskId) async {
    final response = await dioClient.post<Map<String, dynamic>>(
      '${ApiConstants.tasks}/$taskId/cancel',
    );
    return TaskModel.fromJson(_payload(response.data));
  }

  Map<String, dynamic> _payload(Map<String, dynamic>? body) {
    final data = body?['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    return body ?? const {};
  }
}
