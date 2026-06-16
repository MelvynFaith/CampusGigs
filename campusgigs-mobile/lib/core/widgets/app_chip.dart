import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Pill chip (style guide §5). Filter size = 34px; `tiny` = 26px w700 11.5px.
/// Background `chip`; selected = `ink` fill + white text. Used for categories
/// and the segmented filter.
final class AppChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool tiny;
  final Color? background;
  final Color? foreground;

  const AppChip(
    this.label, {
    this.selected = false,
    this.onTap,
    this.tiny = false,
    this.background,
    this.foreground,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final bg = background ?? (selected ? AppColors.ink : AppColors.chip);
    final fg = foreground ?? (selected ? Colors.white : AppColors.text);

    final chip = Container(
      height: tiny ? 26 : 34,
      padding: EdgeInsets.symmetric(horizontal: tiny ? 10 : 14),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: tiny ? 11.5 : 13,
          fontWeight: tiny ? FontWeight.w700 : FontWeight.w600,
          color: fg,
        ),
      ),
    );
    if (onTap == null) return chip;
    return GestureDetector(onTap: onTap, child: chip);
  }
}
