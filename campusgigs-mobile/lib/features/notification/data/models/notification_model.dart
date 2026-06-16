import '../../domain/entities/notification_entity.dart';

final class NotificationModel extends NotificationEntity {
  const NotificationModel({
    required super.id,
    required super.type,
    required super.title,
    required super.body,
    required super.referenceType,
    required super.referenceId,
    required super.taskId,
    required super.read,
    required super.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: (json['id'] ?? json['notificationId'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      referenceType: _nullableString(json['referenceType']),
      referenceId: _nullableString(json['referenceId']),
      taskId: _nullableString(json['taskId']),
      read: json['read'] == true,
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString())
              ?.toLocal() ??
          DateTime.now(),
    );
  }

  /// The per-user SSE push sends the same shape as the REST payload.
  factory NotificationModel.fromSsePayload(Map<String, dynamic> payload) {
    return NotificationModel.fromJson(payload);
  }

  static String? _nullableString(Object? value) {
    if (value == null) {
      return null;
    }
    final text = value.toString();
    return text.isEmpty ? null : text;
  }
}
