import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../theme/app_colors.dart';

/// Inline money value: a small superscript-ish `$` (55% size, w700) + the amount
/// (w800, tabular, tight tracking) + optional muted [suffix]. Used everywhere a
/// dollar value appears (style guide §5).
final class MoneyText extends StatelessWidget {
  final num amount;
  final double size;
  final Color color;
  final String? suffix;

  const MoneyText(
    this.amount, {
    this.size = 28,
    this.color = AppColors.ink,
    this.suffix,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final formatted = NumberFormat.decimalPattern('en_US').format(amount);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: r'$',
            style: TextStyle(
              fontSize: size * 0.55,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          TextSpan(
            text: formatted,
            style: TextStyle(
              fontSize: size,
              fontWeight: FontWeight.w800,
              letterSpacing: size * -0.03,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (suffix != null)
            TextSpan(
              text: ' $suffix',
              style: TextStyle(
                fontSize: size * 0.42,
                fontWeight: FontWeight.w600,
                color: AppColors.text2,
              ),
            ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
