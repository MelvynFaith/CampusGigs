import 'package:campusgigs_mobile/features/bid/domain/entities/bid_entity.dart';
import 'package:campusgigs_mobile/features/bid/presentation/widgets/bid_card_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('BidCardWidget renders bid data and calls onSelect', (
    tester,
  ) async {
    var selected = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BidCardWidget(
            bid: const BidEntity(
              id: 'bid-1',
              taskId: 'task-1',
              freelancerId: 'freelancer-1',
              freelancerUsername: 'alex',
              freelancerImageUrl: null,
              freelancerReputation: 4.7,
              amount: 120,
              estimatedDays: 3,
              bidScore: 0.82,
              proposal: 'I can deliver this campus project quickly.',
              status: 'SUBMITTED',
            ),
            isShortlisted: false,
            onSelect: () => selected = true,
          ),
        ),
      ),
    );

    expect(find.text('alex'), findsOneWidget);
    expect(find.text('4.7'), findsOneWidget);
    expect(find.text(r'$120.00'), findsOneWidget);
    expect(find.text('3 days'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('Score 0.82'), findsOneWidget);
    expect(find.textContaining('campus project'), findsOneWidget);

    await tester.tap(find.text('Select'));
    await tester.pump();

    expect(selected, isTrue);
  });
}
