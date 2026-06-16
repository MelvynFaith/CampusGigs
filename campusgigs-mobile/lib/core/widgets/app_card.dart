import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'cg_tap.dart';

/// The universal container: `paper` fill, 1px `line` border, 24px radius and the
/// single two-tier [cardShadow]. Border + shadow together (never one or the
/// other). Pass [onTap] for press feedback.
final class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? borderColor;
  final double borderWidth;
  final double radius;
  final List<BoxShadow>? shadow;

  const AppCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.borderColor,
    this.borderWidth = 1,
    this.radius = AppRadius.card,
    this.shadow,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(radius);
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: br,
        border: Border.all(
          color: borderColor ?? AppColors.line,
          width: borderWidth,
        ),
        boxShadow: shadow ?? cardShadow,
      ),
      child: Padding(padding: padding, child: child),
    );
    if (onTap == null) return card;
    return CgTap(onTap: onTap, borderRadius: br, child: card);
  }
}
