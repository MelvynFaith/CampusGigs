import 'package:equatable/equatable.dart';

class NotificationEntity extends Equatable {
  final String id;
  final String type;
  final String title;
  final String body;
  final String? referenceType;
  final String? referenceId;
  final String? taskId;
  final bool read;
  final DateTime createdAt;

  const NotificationEntity({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.referenceType,
    required this.referenceId,
    required this.taskId,
    required this.read,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
        id,
        type,
        title,
        body,
        referenceType,
        referenceId,
        taskId,
        read,
        createdAt,
      ];
}
