import 'package:flutter/material.dart';

/// Wraps a child with the standard press feedback: scale to 0.985 while held.
/// Use for cards, hero panels, and any custom tappable surface.
final class CgTap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius? borderRadius;

  const CgTap({
    required this.child,
    this.onTap,
    this.borderRadius,
    super.key,
  });

  @override
  State<CgTap> createState() => _CgTapState();
}

class _CgTapState extends State<CgTap> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap == null) return;
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      child: AnimatedScale(
        scale: _down ? 0.985 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
