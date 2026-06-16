import 'package:flutter/material.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/milestone_entity.dart';

/// Vertical milestone timeline (design §5). Maps each milestone to a
/// [MilestoneStep]; the active (delivered) step reveals deliver/accept actions
/// depending on which callbacks are wired (freelancer delivers, client accepts).
final class MilestoneTrackerWidget extends StatelessWidget {
  final List<MilestoneEntity> milestones;

  /// Total escrow held on the contract. When provided, each step shows its
  /// dollar slice (escrowTotal × percentage); otherwise it shows the percentage.
  final double? escrowTotal;
  final void Function(MilestoneEntity)? onAcceptMilestone;
  final void Function(MilestoneEntity)? onDeliverMilestone;

  const MilestoneTrackerWidget({
    required this.milestones,
    this.escrowTotal,
    this.onAcceptMilestone,
    this.onDeliverMilestone,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    if (milestones.isEmpty) return const SizedBox.shrink();

    return AppCard(
      padding: const EdgeInsets.fromLTRB(17, 18, 17, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < milestones.length; i++)
            _step(milestones[i], i == milestones.length - 1),
        ],
      ),
    );
  }

  Widget _step(MilestoneEntity m, bool last) {
    final canDeliver = (m.status == MilestoneStatus.pending ||
            m.status == MilestoneStatus.revisionRequested) &&
        onDeliverMilestone != null;
    final canAccept =
        m.status == MilestoneStatus.delivered && onAcceptMilestone != null;

    final state = switch (m.status) {
      MilestoneStatus.accepted => MilestoneStepState.done,
      MilestoneStatus.delivered => MilestoneStepState.active,
      _ => MilestoneStepState.pending,
    };

    final dollarSlice =
        escrowTotal == null ? null : escrowTotal! * m.percentage / 100;

    return MilestoneStep(
      index: m.index,
      title: m.title,
      amount: dollarSlice ?? 0,
      amountText: dollarSlice == null ? '${m.percentage}%' : null,
      state: state,
      last: last,
      onAccept: canAccept ? () => onAcceptMilestone!(m) : null,
      onRequestRevision:
          canDeliver ? () => onDeliverMilestone!(m) : null,
    );
  }
}
