import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/task_entity.dart';

/// Gig card matching the design feed: category chip + status pill header, title,
/// 2-line description, divider, then a BUDGET eyebrow + money on the left with
/// bid count and posted-age on the right.
final class TaskCardWidget extends StatelessWidget {
  final TaskEntity task;
  final VoidCallback? onTap;

  const TaskCardWidget({
    required this.task,
    this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final age = DateTime.now().difference(task.createdAt).inDays;

    return Hero(
      tag: 'task-${task.id}',
      child: Material(
        color: Colors.transparent,
        child: AppCard(
          onTap: onTap,
          padding: const EdgeInsets.all(17),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppChip(task.category, tiny: true),
                  const Spacer(),
                  StatusPill(task.status),
                  const SizedBox(width: 10),
                  const Icon(Icons.bookmark_border_rounded,
                      size: 18, color: AppColors.text3),
                ],
              ),
              const SizedBox(height: 13),
              Text(
                task.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.cardTitle,
              ),
              const SizedBox(height: 8),
              Text(
                task.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.sub,
              ),
              const SizedBox(height: 13),
              const Divider(height: 1),
              const SizedBox(height: 13),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('BUDGET', style: AppTextStyles.eyebrow),
                      const SizedBox(height: 2),
                      MoneyText(task.budget, size: 21),
                    ],
                  ),
                  const Spacer(),
                  _meta(Icons.person_outline_rounded, '${task.bidCount} bids'),
                  const SizedBox(width: 12),
                  _meta(Icons.schedule_rounded, _ageLabel(age)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _meta(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.text2),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.text2,
          ),
        ),
      ],
    );
  }

  String _ageLabel(int days) {
    if (days <= 0) return 'today';
    if (days == 1) return '1d';
    if (days < 7) return '${days}d';
    final weeks = (days / 7).floor();
    return '${weeks}w';
  }
}
