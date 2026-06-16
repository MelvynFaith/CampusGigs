import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// CampusGigs type scale — Plus Jakarta Sans, geometric with tight negative
/// tracking on headings. Numbers are always w800 + tabular figures.
///
/// Existing Material-named styles (headlineLarge … labelLarge) are kept so call
/// sites don't break, but their values now follow the Fineed style guide.
abstract final class AppTextStyles {
  static TextStyle _j(
    double size,
    FontWeight weight, {
    double? spacing,
    double? height,
    Color? color,
  }) =>
      GoogleFonts.plusJakartaSans(
        fontSize: size,
        fontWeight: weight,
        letterSpacing: spacing,
        height: height,
        color: color ?? AppColors.text,
      );

  // ─── Design tokens (prefer these in new code) ──────────────────────────────
  static final TextStyle h1 =
      _j(26, FontWeight.w800, spacing: -0.5, height: 1.05); // screen titles
  static final TextStyle h2 =
      _j(19, FontWeight.w700, spacing: -0.3, height: 1.15); // section headers
  static final TextStyle cardTitle =
      _j(16.5, FontWeight.w700, spacing: -0.25, height: 1.25);

  static final TextStyle body =
      _j(14, FontWeight.w500, height: 1.5, color: AppColors.text);
  static final TextStyle sub =
      _j(13.5, FontWeight.w500, height: 1.45, color: AppColors.text2);

  static final TextStyle eyebrow =
      _j(11, FontWeight.w700, spacing: 1.4, color: AppColors.text3);
  static final TextStyle chipText = _j(13, FontWeight.w600);
  static final TextStyle micro =
      _j(11.5, FontWeight.w700, color: AppColors.text2);

  /// Money / scores / stats — pair with [FontFeature.tabularFigures].
  static final TextStyle money = _j(28, FontWeight.w800, spacing: -0.8)
      .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  // ─── Material-named styles (kept; values per style guide §3) ────────────────
  static final TextStyle headlineLarge =
      _j(26, FontWeight.w800, spacing: -0.5, height: 1.05);
  static final TextStyle headlineMedium = _j(22, FontWeight.w800, spacing: -0.5);
  static final TextStyle titleLarge =
      _j(19, FontWeight.w700, spacing: -0.3, height: 1.15);
  static final TextStyle titleMedium =
      _j(16.5, FontWeight.w700, spacing: -0.25, height: 1.25);
  static final TextStyle bodyLarge =
      _j(14, FontWeight.w500, height: 1.5, color: AppColors.text);
  static final TextStyle bodyMedium =
      _j(13.5, FontWeight.w500, height: 1.45, color: AppColors.text2);
  static final TextStyle labelLarge = _j(15.5, FontWeight.w700);
}
