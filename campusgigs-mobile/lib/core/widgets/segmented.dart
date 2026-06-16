import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Segmented switcher (style guide §5): a 3px-padded pill track. Selected
/// segment = ink fill + white text (or lime + ink text on dark panels via
/// [dark]). Used for in-screen tabs and role/context switches.
final class Segmented extends StatelessWidget {
  final List<String> options;
  final String value;
  final ValueChanged<String> onChanged;
  final bool dark;

  const Segmented({
    required this.options,
    required this.value,
    required this.onChanged,
    this.dark = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: dark ? Colors.white.withValues(alpha: 0.1) : AppColors.chip,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: options.map((o) {
          final on = o == value;
          final bg = on
              ? (dark ? AppColors.lime : AppColors.ink)
              : Colors.transparent;
          final fg = on
              ? (dark ? AppColors.onLime : Colors.white)
              : (dark ? Colors.white.withValues(alpha: 0.7) : AppColors.text2);
          return GestureDetector(
            onTap: () => onChanged(o),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                o,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.1,
                  color: fg,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
