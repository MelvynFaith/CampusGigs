import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../models/notification_model.dart';

abstract interface class NotificationRemoteDataSource {
  Future<List<NotificationModel>> getNotifications({
    DateTime? before,
    int? size,
  });

  Future<int> unreadCount();

  Future<void> markRead(String notificationId);

  Future<void> markAllRead();
}

final class NotificationRemoteDataSourceImpl
    implements NotificationRemoteDataSource {
  final DioClient dioClient;

  const NotificationRemoteDataSourceImpl(this.dioClient);

  @override
  Future<List<NotificationModel>> getNotifications({
    DateTime? before,
    int? size,
  }) async {
    final response = await dioClient.get<Map<String, dynamic>>(
      ApiConstants.notifications,
      queryParameters: {
        if (before != null) 'before': before.toUtc().toIso8601String(),
        if (size != null) 'size': size,
      },
    );
    final data = response.data?['data'];
    if (data is! List) {
      return const [];
    }
    return data
        .whereType<Map<String, dynamic>>()
        .map(NotificationModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<int> unreadCount() async {
    final response = await dioClient.get<Map<String, dynamic>>(
      '${ApiConstants.notifications}/unread-count',
    );
    final data = _payload(response.data);
    final count = data['unreadCount'];
    if (count is num) {
      return count.toInt();
    }
    return int.tryParse(count?.toString() ?? '') ?? 0;
  }

  @override
  Future<void> markRead(String notificationId) async {
    await dioClient.put<Map<String, dynamic>>(
      '${ApiConstants.notifications}/$notificationId/read',
    );
  }

  @override
  Future<void> markAllRead() async {
    await dioClient.put<Map<String, dynamic>>(
      '${ApiConstants.notifications}/read-all',
    );
  }

  Map<String, dynamic> _payload(Map<String, dynamic>? body) {
    final data = body?['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    return body ?? const {};
  }
}
