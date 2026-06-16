import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/notification_entity.dart';

final class NotificationTile extends StatelessWidget {
  final NotificationEntity notification;
  final VoidCallback onTap;

  const NotificationTile({
    required this.notification,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final unread = !notification.read;
    return Material(
      color: unread
          ? AppColors.lime.withValues(alpha: 0.12)
          : AppColors.paper,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _color(notification.type).withValues(alpha: 0.15),
          child: Icon(_icon(notification.type), color: _color(notification.type)),
        ),
        title: Text(
          notification.title,
          style: TextStyle(
            fontWeight: unread ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(notification.body),
            const SizedBox(height: 4),
            Text(
              _relativeTime(notification.createdAt),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ],
        ),
        isThreeLine: true,
        trailing: unread
            ? const Icon(Icons.circle, size: 10, color: AppColors.limeDeep)
            : null,
        onTap: onTap,
      ),
    );
  }

  IconData _icon(String type) {
    return switch (type) {
      'BID_PLACED' => Icons.gavel_outlined,
      'CONTRACT_STATUS_CHANGED' => Icons.assignment_outlined,
      'MILESTONE_ACCEPTED' => Icons.check_circle_outline,
      'DISPUTE_RAISED' => Icons.report_problem_outlined,
      'CHAT_MESSAGE' => Icons.chat_bubble_outline,
      _ => Icons.notifications_outlined,
    };
  }

  Color _color(String type) {
    return switch (type) {
      'BID_PLACED' => AppColors.primary,
      'CONTRACT_STATUS_CHANGED' => AppColors.secondary,
      'MILESTONE_ACCEPTED' => AppColors.secondary,
      'DISPUTE_RAISED' => AppColors.warning,
      'CHAT_MESSAGE' => AppColors.primary,
      _ => AppColors.textSecondary,
    };
  }

  String _relativeTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) {
      return 'Just now';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    }
    if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    }
    return DateFormat.yMMMd().format(time);
  }
}
