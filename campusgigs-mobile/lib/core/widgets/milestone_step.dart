import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'cg_button.dart';
import 'money_text.dart';

enum MilestoneStepState { done, active, pending }

/// One node of the contract milestone timeline (style guide §5). Node is a 30px
/// circle: done → lime + check, active → ink + index, pending → paper + line
/// border + muted index. The connector below is `limeDeep` when this step is
/// released (done), else `line`. The active step reveals Accept/Release +
/// Request-revision actions; the next step to work on reveals Deliver. Each step shows its escrow slice via [MoneyText].
final class MilestoneStep extends StatelessWidget {
  final int index;
  final String title;

  /// Escrow slice as a dollar value, rendered via [MoneyText]. Ignored when
  /// [amountText] is provided.
  final num amount;

  /// Optional pre-formatted trailing label (e.g. "33%") used instead of the
  /// dollar [amount] when the dollar slice isn't known.
  final String? amountText;
  final MilestoneStepState state;
  final bool last;
  final VoidCallback? onAccept;
  final VoidCallback? onRequestRevision;
  final VoidCallback? onDeliver;

  const MilestoneStep({
    required this.index,
    required this.title,
    required this.amount,
    required this.state,
    this.amountText,
    this.last = false,
    this.onAccept,
    this.onRequestRevision,
    this.onDeliver,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final done = state == MilestoneStepState.done;
    final active = state == MilestoneStepState.active;
    final ringColor = done
        ? AppColors.limeDeep
        : active
            ? AppColors.ink
            : AppColors.line;
    final fillColor = done
        ? AppColors.lime
        : active
            ? AppColors.ink
            : AppColors.paper;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: fillColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: ringColor, width: 2),
                ),
                alignment: Alignment.center,
                child: done
                    ? const Icon(Icons.check_rounded,
                        size: 16, color: AppColors.onLime)
                    : Text(
                        '$index',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: active ? Colors.white : AppColors.text3,
                        ),
                      ),
              ),
              if (!last)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    color: done ? AppColors.limeDeep : AppColors.line,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: state == MilestoneStepState.pending
                                ? AppColors.text3
                                : AppColors.text,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (amountText != null)
                        Text(
                          amountText!,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: done ? AppColors.text : AppColors.text2,
                          ),
                        )
                      else
                        MoneyText(
                          amount,
                          size: 15,
                          color: done ? AppColors.text : AppColors.text2,
                        ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  _statusChip(done, active),
                  if (onDeliver != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: CgButton.lime(
                        label: 'Deliver milestone',
                        small: true,
                        onPressed: onDeliver,
                      ),
                    ),
                  if (active && (onAccept != null || onRequestRevision != null))
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: CgButton.lime(
                              label: 'Accept & release',
                              small: true,
                              onPressed: onAccept,
                            ),
                          ),
                          if (onRequestRevision != null) ...[
                            const SizedBox(width: 9),
                            Expanded(
                              child: CgButton.ghost(
                                label: 'Request revision',
                                small: true,
                                onPressed: onRequestRevision,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusChip(bool done, bool active) {
    final (String label, Color dot, Color bg) = done
        ? ('Released', AppColors.stDone, AppColors.stOpen.withValues(alpha: 0.14))
        : active
            ? (
                'Awaiting your review',
                AppColors.stReview,
                AppColors.stReview.withValues(alpha: 0.16)
              )
            : ('Not started', AppColors.stCancel, AppColors.chip);
    return Container(
      height: 24,
      padding: const EdgeInsets.only(left: 8, right: 9),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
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
}
