import 'package:campusgigs_mobile/features/shared/widgets/escrow_progress_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('EscrowProgressBar renders progress and amount labels', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: EscrowProgressBar(
            total: 1000,
            released: 250,
          ),
        ),
      ),
    );

    final indicator = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );

    expect(indicator.value, 0.25);
    expect(find.text('Released: \$250.00'), findsOneWidget);
    expect(find.text('Total: \$1,000.00'), findsOneWidget);
  });
}
