import 'package:campusgigs_mobile/core/widgets/milestone_step.dart';
import 'package:campusgigs_mobile/features/contract/domain/entities/milestone_entity.dart';
import 'package:campusgigs_mobile/features/contract/presentation/widgets/milestone_tracker_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('MilestoneTrackerWidget renders correct step states', (
    tester,
  ) async {
    MilestoneEntity? accepted;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MilestoneTrackerWidget(
            milestones: const [
              MilestoneEntity(
                id: 'm1',
                index: 0,
                title: 'Draft',
                percentage: 30,
                status: MilestoneStatus.accepted,
              ),
              MilestoneEntity(
                id: 'm2',
                index: 1,
                title: 'Final',
                percentage: 60,
                status: MilestoneStatus.delivered,
              ),
              MilestoneEntity(
                id: 'm3',
                index: 2,
                title: 'Launch',
                percentage: 10,
                status: MilestoneStatus.pending,
              ),
            ],
            onAcceptMilestone: (milestone) => accepted = milestone,
          ),
        ),
      ),
    );

    final steps =
        tester.widgetList<MilestoneStep>(find.byType(MilestoneStep)).toList();

    expect(steps, hasLength(3));
    expect(steps[0].state, MilestoneStepState.done);
    expect(steps[1].state, MilestoneStepState.active);
    expect(steps[2].state, MilestoneStepState.pending);
    expect(find.text('Released'), findsOneWidget);
    expect(find.text('Awaiting your review'), findsOneWidget);
    expect(find.text('Not started'), findsOneWidget);

    await tester.tap(find.text('Accept & release'));
    await tester.pump();

    expect(accepted?.id, 'm2');
  });

  testWidgets('freelancer can deliver only the next milestone', (tester) async {
    MilestoneEntity? delivered;
    const pending = MilestoneStatus.pending;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MilestoneTrackerWidget(
            milestones: const [
              MilestoneEntity(
                  id: 'm1', index: 1, title: 'A', percentage: 50, status: pending),
              MilestoneEntity(
                  id: 'm2', index: 2, title: 'B', percentage: 50, status: pending),
            ],
            onDeliverMilestone: (milestone) => delivered = milestone,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Deliver milestone'));

    expect(delivered?.id, 'm1');
  });
}
