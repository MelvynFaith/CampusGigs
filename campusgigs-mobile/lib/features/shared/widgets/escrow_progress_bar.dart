import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/money_text.dart';

/// Released-vs-total escrow meter. Lime fill on a soft track, with `Released`
/// and `Total` money labels beneath. Set [dark] when placed on an ink panel.
final class EscrowProgressBar extends StatelessWidget {
  final num total;
  final num released;
  final bool dark;

  const EscrowProgressBar({
    required this.total,
    required this.released,
    this.dark = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final safeTotal = total <= 0 ? 0.0 : total.toDouble();
    final safeReleased = released < 0 ? 0.0 : released.toDouble();
    final progress =
        safeTotal == 0 ? 0.0 : (safeReleased / safeTotal).clamp(0.0, 1.0);
    final labelColor =
        dark ? Colors.white.withValues(alpha: 0.6) : AppColors.text2;
    final amountColor = dark ? Colors.white : AppColors.text;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 8,
            color: dark ? Colors.white.withValues(alpha: 0.14) : AppColors.line,
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: progress,
              child: Container(color: AppColors.lime),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _label('Released', safeReleased, labelColor, amountColor),
            _label('Total', safeTotal, labelColor, amountColor),
          ],
        ),
      ],
    );
  }

  Widget _label(String text, num amount, Color labelColor, Color amountColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text.toUpperCase(),
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: labelColor,
          ),
        ),
        const SizedBox(height: 3),
        MoneyText(amount, size: 16, color: amountColor),
      ],
    );
  }
}
