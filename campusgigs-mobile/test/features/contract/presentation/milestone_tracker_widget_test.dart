import 'package:campusgigs_mobile/features/contract/domain/entities/milestone_entity.dart';
import 'package:campusgigs_mobile/features/contract/presentation/widgets/milestone_tracker_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('MilestoneTrackerWidget renders milestone steps', (tester) async {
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
                percentage: 70,
                status: MilestoneStatus.delivered,
              ),
            ],
            onAcceptMilestone: (milestone) => accepted = milestone,
          ),
        ),
      ),
    );

    expect(find.byType(Stepper), findsOneWidget);
    expect(find.text('Draft'), findsOneWidget);
    expect(find.text('Final'), findsOneWidget);
    expect(find.text('70% of contract'), findsOneWidget);

    await tester.tap(find.text('Accept milestone'));

    expect(accepted?.id, 'm2');
  });
}
