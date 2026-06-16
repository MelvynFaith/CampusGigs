import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Height-24 pill: a 7px dot in the status color + label (11.5px w700). The dot
/// carries the hue; the pill background stays `chip` (style guide §5). Accepts an
/// enum or a string of any backend state (TaskStatus, ContractStatus,
/// MilestoneStatus, BidStatus, DisputeStatus) and normalizes it.
final class StatusPill extends StatelessWidget {
  final dynamic status;

  const StatusPill(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final raw = (status is Enum ? (status as Enum).name : status?.toString() ?? '')
        .split('.')
        .last
        .toUpperCase();
    final (String label, Color color) = _map(raw);

    return Container(
      height: 24,
      padding: const EdgeInsets.only(left: 8, right: 9),
      decoration: BoxDecoration(
        color: AppColors.chip,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
  }

  static (String, Color) _map(String raw) {
    return switch (raw) {
      'OPEN' => ('Open', AppColors.stOpen),
      'ACTIVE' => ('Active', AppColors.stOpen),
      'IN_PROGRESS' || 'INPROGRESS' => ('In progress', AppColors.stProgress),
      'PENDING_REVIEW' ||
      'PENDINGREVIEW' ||
      'DELIVERED' ||
      'IN_REVIEW' ||
      'SUBMITTED' ||
      'AWAITING_REVIEW' =>
        ('In review', AppColors.stReview),
      'COMPLETED' || 'RELEASED' || 'ACCEPTED' || 'SETTLED' =>
        ('Completed', AppColors.stDone),
      'REFUNDED' || 'PARTIALLY_SETTLED' => ('Refunded', AppColors.stDone),
      'DISPUTED' || 'AUTO_DISPUTED' => ('Disputed', AppColors.stDispute),
      'OVERDUE' || 'DEACTIVATED' || 'REJECTED' || 'VOIDED' =>
        ('Overdue', AppColors.stDispute),
      'CANCELLED' || 'PENDING' || 'NOT_STARTED' =>
        (_titleCase(raw), AppColors.stCancel),
      _ => (_titleCase(raw), AppColors.stCancel),
    };
  }

  static String _titleCase(String raw) {
    if (raw.isEmpty) return raw;
    final words = raw.toLowerCase().replaceAll('_', ' ').split(' ');
    return words
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }
}
