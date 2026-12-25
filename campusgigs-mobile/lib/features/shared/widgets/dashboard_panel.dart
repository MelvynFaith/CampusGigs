import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

final class DashboardPanel extends StatelessWidget {
  final Widget child;

  const DashboardPanel({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
        boxShadow: cardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: child,
      ),
    );
  }
}
