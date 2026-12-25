import 'package:flutter/material.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/milestone_entity.dart';

/// Vertical milestone timeline (design §5). Maps each milestone to a
/// [MilestoneStep] and offers only the action the backend will take next: it
/// always works on the first deliverable or first delivered milestone.
final class MilestoneTrackerWidget extends StatelessWidget {
  final List<MilestoneEntity> milestones;

  /// Total escrow held on the contract. When provided, each step shows its
  /// dollar slice (escrowTotal × percentage); otherwise it shows the percentage.
  final double? escrowTotal;
  final void Function(MilestoneEntity)? onAcceptMilestone;
  final void Function(MilestoneEntity)? onDeliverMilestone;
  final VoidCallback? onRequestRevision;

  const MilestoneTrackerWidget({
    required this.milestones,
    this.escrowTotal,
    this.onAcceptMilestone,
    this.onDeliverMilestone,
    this.onRequestRevision,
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
    final canDeliver =
        onDeliverMilestone != null && identical(m, _first(_isDeliverable));
    final canRevise =
        onRequestRevision != null && identical(m, _first(_isDelivered));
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
      onRequestRevision: canRevise ? onRequestRevision : null,
      onDeliver: canDeliver ? () => onDeliverMilestone!(m) : null,
    );
  }

  static bool _isDeliverable(MilestoneEntity m) =>
      m.status == MilestoneStatus.pending ||
      m.status == MilestoneStatus.revisionRequested;

  static bool _isDelivered(MilestoneEntity m) =>
      m.status == MilestoneStatus.delivered;

  MilestoneEntity? _first(bool Function(MilestoneEntity) test) {
    for (final milestone in milestones) {
      if (test(milestone)) return milestone;
    }
    return null;
  }
}
