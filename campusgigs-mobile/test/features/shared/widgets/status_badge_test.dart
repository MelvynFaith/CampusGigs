import 'package:campusgigs_mobile/core/theme/app_colors.dart';
import 'package:campusgigs_mobile/features/shared/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('StatusBadge maps each core status value to expected color', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Wrap(
            children: [
              StatusBadge(status: 'OPEN'),
              StatusBadge(status: 'IN_PROGRESS'),
              StatusBadge(status: 'COMPLETED'),
              StatusBadge(status: 'DISPUTED'),
              StatusBadge(status: 'AUTO_DISPUTED'),
              StatusBadge(status: 'CANCELLED'),
              StatusBadge(status: 'PENDING_REVIEW'),
            ],
          ),
        ),
      ),
    );

    expect(_dotColorFor('OPEN'), AppColors.stOpen);
    expect(_dotColorFor('IN_PROGRESS'), AppColors.stProgress);
    expect(_dotColorFor('COMPLETED'), AppColors.stDone);
    expect(_dotColorFor('DISPUTED'), AppColors.stDispute);
    expect(_dotColorFor('AUTO_DISPUTED'), AppColors.stDispute);
    expect(_dotColorFor('CANCELLED'), AppColors.stCancel);
    expect(_dotColorFor('PENDING_REVIEW'), AppColors.stReview);
  });
}

/// The status colour is carried by the pill's circular dot.
Color? _dotColorFor(String status) {
  final dot = find
      .descendant(
        of: find.byWidgetPredicate(
          (w) => w is StatusBadge && w.status == status,
        ),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration! as BoxDecoration).shape == BoxShape.circle,
        ),
      )
      .evaluate()
      .single
      .widget as Container;
  return (dot.decoration! as BoxDecoration).color;
}
