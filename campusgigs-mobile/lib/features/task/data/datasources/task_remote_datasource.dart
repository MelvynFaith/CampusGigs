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
  Future<List<TaskModel>> getMyTasks();
  Future<void> selectBid({required String taskId, required String bidId});
  Future<void> cancelTask(String taskId);
  Future<String> getContractId(String taskId);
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
  Future<List<TaskModel>> getMyTasks() async {
    final response = await dioClient.get<Map<String, dynamic>>(
      '${ApiConstants.me}/tasks',
    );
    return (response.data!['data'] as List)
        .cast<Map<String, dynamic>>()
        .map(TaskModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<void> selectBid({
    required String taskId,
    required String bidId,
  }) async {
    await dioClient.post<void>(
      '${ApiConstants.tasks}/$taskId/select-bid',
      data: {'bidId': bidId},
    );
  }

  @override
  Future<void> cancelTask(String taskId) async {
    await dioClient.put<void>('${ApiConstants.tasks}/$taskId/cancel');
  }

  @override
  Future<String> getContractId(String taskId) async {
    final response = await dioClient.get<Map<String, dynamic>>(
      '${ApiConstants.tasks}/$taskId/contract',
    );
    return _payload(response.data)['id'].toString();
  }

  Map<String, dynamic> _payload(Map<String, dynamic>? body) {
    final data = body?['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    return body ?? const {};
  }
}
