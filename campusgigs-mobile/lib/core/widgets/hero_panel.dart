import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Black "hero" panel for money & trust (style guide §5). `ink` fill, 26px
/// radius, with a large lime circle bleeding off one corner (decorative, low
/// opacity). Eyebrow in lime + uppercase; big white/lime numbers inside [child].
///
/// Only three places use it: Wallet balance, Contract escrow, Featured gig.
/// **Max one black panel per screen.**
final class HeroPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Alignment circleCorner;
  final double circleOpacity;

  const HeroPanel({
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.circleCorner = Alignment.topRight,
    this.circleOpacity = 0.14,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: DecoratedBox(
        decoration: const BoxDecoration(color: AppColors.ink),
        child: Stack(
          children: [
            Positioned(
              right: circleCorner.x > 0 ? -40 : null,
              left: circleCorner.x < 0 ? -40 : null,
              top: circleCorner.y < 0 ? -40 : null,
              bottom: circleCorner.y > 0 ? -50 : null,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.lime.withValues(alpha: circleOpacity),
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

/// Lime uppercase eyebrow used inside hero panels (e.g. "IN ESCROW",
/// "FEATURED TODAY"), optionally with a leading icon.
final class HeroEyebrow extends StatelessWidget {
  final String label;
  final IconData? icon;

  const HeroEyebrow(this.label, {this.icon, super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 15, color: AppColors.lime),
          const SizedBox(width: 7),
        ],
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
            color: AppColors.lime,
          ),
        ),
      ],
    );
  }
}
