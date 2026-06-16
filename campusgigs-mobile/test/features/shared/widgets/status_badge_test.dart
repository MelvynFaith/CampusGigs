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

    expect(_chipFor('OPEN').side?.color, AppColors.primary);
    expect(_chipFor('IN_PROGRESS').side?.color, AppColors.warning);
    expect(_chipFor('COMPLETED').side?.color, AppColors.secondary);
    expect(_chipFor('DISPUTED').side?.color, AppColors.error);
    expect(_chipFor('AUTO_DISPUTED').side?.color, AppColors.error);
    expect(_chipFor('CANCELLED').side?.color, Colors.grey);
    expect(_chipFor('PENDING_REVIEW').side?.color, AppColors.textSecondary);
  });
}

RawChip _chipFor(String label) {
  return find
      .ancestor(
        of: find.text(label),
        matching: find.byType(RawChip),
      )
      .evaluate()
      .single
      .widget as RawChip;
}
