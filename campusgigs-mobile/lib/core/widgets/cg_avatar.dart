import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Initials avatar (no fake photos). Warm tint background derived from the name,
/// ink initials. Optional lime [ring]. Falls back to a network [imageUrl] when
/// one is supplied.
final class CgAvatar extends StatelessWidget {
  final String name;
  final double size;
  final bool ring;
  final String? imageUrl;

  const CgAvatar(
    this.name, {
    this.size = 38,
    this.ring = false,
    this.imageUrl,
    super.key,
  });

  static const _bg = [
    Color(0xFFDDE9C4),
    Color(0xFFE7DFC4),
    Color(0xFFC9E3DA),
    Color(0xFFE3D2C9),
    Color(0xFFD6DBE6),
    Color(0xFFE6D6DF),
  ];

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final parts = trimmed.isEmpty ? ['?'] : trimmed.split(RegExp(r'\s+'));
    final initials = parts
        .take(2)
        .map((w) => w.isEmpty ? '' : w[0])
        .join()
        .toUpperCase();
    final code = trimmed.isEmpty
        ? 0
        : trimmed.codeUnitAt(0) +
            (trimmed.length > 1 ? trimmed.codeUnitAt(1) : 0);
    final bg = _bg[code % _bg.length];

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        image: imageUrl != null && imageUrl!.isNotEmpty
            ? DecorationImage(
                image: NetworkImage(imageUrl!), fit: BoxFit.cover)
            : null,
        boxShadow: ring
            ? const [
                BoxShadow(color: AppColors.paper, spreadRadius: 2.5),
                BoxShadow(color: AppColors.lime, spreadRadius: 4),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: imageUrl != null && imageUrl!.isNotEmpty
          ? null
          : Text(
              initials,
              style: TextStyle(
                fontSize: size * 0.36,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: AppColors.ink,
              ),
            ),
    );
  }
}

/// Star + numeric rating (rating stars use the dedicated `star` color).
final class CgStars extends StatelessWidget {
  final double value;
  final double size;

  const CgStars(this.value, {this.size = 13, super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_rounded, size: size + 3, color: AppColors.star),
        const SizedBox(width: 3),
        Text(
          value.toStringAsFixed(1),
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w800,
            color: AppColors.text,
          ),
        ),
      ],
    );
  }
}
