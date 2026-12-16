import 'package:campusgigs_mobile/core/widgets/money_text.dart';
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

    final fill = tester.widget<FractionallySizedBox>(
      find.descendant(
        of: find.byType(EscrowProgressBar),
        matching: find.byType(FractionallySizedBox),
      ),
    );

    expect(fill.widthFactor, 0.25);
    expect(find.text('RELEASED'), findsOneWidget);
    expect(find.text('TOTAL'), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is MoneyText && w.amount == 250),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate((w) => w is MoneyText && w.amount == 1000),
      findsOneWidget,
    );
  });
}
