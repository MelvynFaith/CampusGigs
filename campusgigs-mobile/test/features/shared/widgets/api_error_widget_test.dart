import 'package:campusgigs_mobile/core/error/failures.dart';
import 'package:campusgigs_mobile/features/shared/widgets/api_error_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('ApiErrorWidget shows failure message and fires retry callback', (
    tester,
  ) async {
    var retryCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ApiErrorWidget(
            failure: const NetworkFailure('Network down'),
            onRetry: () => retryCount++,
          ),
        ),
      ),
    );

    expect(find.text('Network down'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();

    expect(retryCount, 1);
  });
}
