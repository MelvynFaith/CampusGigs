import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Signature component: visualizes the weighted bid ranking
/// (40% price · 35% reputation · 25% completion). Three rows of
/// label · 6px track · value. Track fills `ink`, or `limeDeep` when value ≥ 80.
/// On dark panels ([dark] = true) the track is white-14% and fills lime.
/// Values are 0–100. Always shows the weights — the ranking must stay legible.
final class ScoreBars extends StatelessWidget {
  final num price;
  final num reputation;
  final num completion;
  final bool compact;
  final bool dark;

  const ScoreBars({
    required this.price,
    required this.reputation,
    required this.completion,
    this.compact = false,
    this.dark = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final rows = <(String, num)>[
      ('Price', price),
      ('Reputation', reputation),
      ('Completion', completion),
    ];
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) SizedBox(height: compact ? 7 : 9),
          _row(rows[i].$1, rows[i].$2),
        ],
      ],
    );
  }

  Widget _row(String label, num value) {
    final v = value.clamp(0, 100).toDouble();
    final fillColor = dark
        ? AppColors.lime
        : (v >= 80 ? AppColors.limeDeep : AppColors.ink);
    final trackColor =
        dark ? Colors.white.withValues(alpha: 0.14) : AppColors.line;
    final labelColor =
        dark ? Colors.white.withValues(alpha: 0.6) : AppColors.text2;
    final valueColor = dark ? Colors.white : AppColors.text;

    return Row(
      children: [
        SizedBox(
          width: dark ? 80 : 76,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: labelColor,
            ),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 6,
              color: trackColor,
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: v / 100,
                child: Container(color: fillColor),
              ),
            ),
          ),
        ),
        const SizedBox(width: 9),
        SizedBox(
          width: 26,
          child: Text(
            v.round().toString(),
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: valueColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
