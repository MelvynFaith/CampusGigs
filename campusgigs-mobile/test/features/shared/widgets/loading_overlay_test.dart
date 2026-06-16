import 'package:campusgigs_mobile/features/shared/widgets/loading_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('LoadingOverlay absorbs taps when loading', (tester) async {
    var tapCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: LoadingOverlay(
          isLoading: true,
          child: TextButton(
            onPressed: () => tapCount++,
            child: const Text('Tap'),
          ),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.tap(find.text('Tap'), warnIfMissed: false);

    expect(tapCount, 0);
  });

  testWidgets('LoadingOverlay allows taps when not loading', (tester) async {
    var tapCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: LoadingOverlay(
          isLoading: false,
          child: TextButton(
            onPressed: () => tapCount++,
            child: const Text('Tap'),
          ),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.tap(find.text('Tap'));

    expect(tapCount, 1);
  });
}
