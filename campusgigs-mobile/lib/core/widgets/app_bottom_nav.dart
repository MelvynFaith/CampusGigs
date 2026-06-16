import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Bottom nav (style guide §5): `paper` with a top 1px line border. Four
/// line-icon items (text3, active ink) around a centered lime FAB (56px, 20px
/// radius, lime glow) that floats up ~22px for "post a gig". Labels 10px w700.
final class AppBottomNav extends StatelessWidget {
  /// 0 Browse · 1 Gigs · 2 Wallet · 3 Profile (the FAB is separate).
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onFabTap;

  /// Center FAB glyph — `add` for clients (post a gig), `search` for freelancers
  /// (find work). The FAB is always present so the bar stays balanced.
  final IconData fabIcon;

  const AppBottomNav({
    required this.currentIndex,
    required this.onTap,
    required this.onFabTap,
    this.fabIcon = Icons.add_rounded,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.paper,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      padding: EdgeInsets.fromLTRB(20, 10, 20, bottomInset + 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _item(0, Icons.home_outlined, Icons.home_rounded, 'Browse'),
          _item(1, Icons.work_outline_rounded, Icons.work_rounded, 'Gigs'),
          _fab(),
          _item(2, Icons.account_balance_wallet_outlined,
              Icons.account_balance_wallet_rounded, 'Wallet'),
          _item(3, Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
        ],
      ),
    );
  }

  Widget _item(int index, IconData icon, IconData activeIcon, String label) {
    final on = currentIndex == index;
    final color = on ? AppColors.ink : AppColors.text3;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onTap(index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(on ? activeIcon : icon, size: 24, color: color),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _fab() {
    return Transform.translate(
      offset: const Offset(0, -22),
      child: GestureDetector(
        onTap: onFabTap,
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppColors.lime,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.limeDeep.withValues(alpha: 0.6),
                blurRadius: 20,
                offset: const Offset(0, 8),
                spreadRadius: -6,
              ),
            ],
          ),
          child: Icon(fabIcon, size: 28, color: AppColors.onLime),
        ),
      ),
    );
  }
}
