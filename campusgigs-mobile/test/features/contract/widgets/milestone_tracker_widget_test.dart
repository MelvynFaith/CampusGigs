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

    final stepper = tester.widget<Stepper>(find.byType(Stepper));

    expect(stepper.currentStep, 1);
    expect(stepper.steps[0].state, StepState.complete);
    expect(stepper.steps[0].isActive, isTrue);
    expect(stepper.steps[1].state, StepState.indexed);
    expect(stepper.steps[1].isActive, isTrue);
    expect(stepper.steps[2].state, StepState.indexed);
    expect(stepper.steps[2].isActive, isFalse);
    expect(find.text('ACCEPTED'), findsOneWidget);
    expect(find.text('DELIVERED'), findsOneWidget);
    expect(find.text('PENDING'), findsOneWidget);

    await tester.tap(find.text('Accept milestone'));
    await tester.pump();

    expect(accepted?.id, 'm2');
  });
}
