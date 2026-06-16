import 'package:flutter/material.dart';

// ─── CampusGigs "Fineed" palette ─────────────────────────────────────────────
// Lime + black + white. Single electric lime accent, near-black ink on warm
// off-white. Legacy blue names below are kept as aliases so existing call sites
// keep compiling while screens migrate to the new tokens.

// Brand
const Color lime = Color(0xFFB8E62E); // primary accent / CTAs / highlights
const Color limeDeep = Color(0xFF9ED00F); // pressed lime, progress fills
const Color onLime = Color(0xFF10120A); // text/icons ON lime surfaces

// Ink (near-black)
const Color ink = Color(0xFF10120A); // hero panels, primary buttons, dark text
const Color inkSoft = Color(0xFF1D1F14); // secondary dark surfaces

// Surfaces
const Color paper = Color(0xFFFFFFFF); // cards, sheets, app bar
const Color screen = Color(0xFFF6F7F2); // app background (warm off-white)
const Color chip = Color(0xFFEFF1E9); // chips, inset wells, segmented track

// Lines
const Color line = Color(0xFFE6E8DF); // card borders, dividers
const Color lineSoft = Color(0xFFEEF0E8); // inner dividers

// Text
const Color text = Color(0xFF15170D); // primary
const Color text2 = Color(0xFF74786A); // secondary / labels
const Color text3 = Color(0xFFA4A89A); // tertiary / placeholders / muted icons

// Status (gig / contract / milestone state)
const Color stOpen = Color(0xFF7CB80B);
const Color stProgress = Color(0xFF3B82F6);
const Color stReview = Color(0xFFE0A52E);
const Color stDone = Color(0xFF23A95E);
const Color stDispute = Color(0xFFE5654B);
const Color stCancel = Color(0xFF9AA08F);

const Color star = Color(0xFFF2B616); // rating stars only

// ─── Legacy aliases (deprecated — migrate to the tokens above) ───────────────
const Color primary = ink;
const Color secondary = stDone;
const Color error = stDispute;
const Color warning = stReview;
const Color background = screen;
const Color surface = paper;
const Color textPrimary = text;
const Color textSecondary = text2;
const Color cardBackground = chip;
const Color lightBlueTint = chip;

abstract final class AppColors {
  // Brand
  static const Color lime = Color(0xFFB8E62E);
  static const Color limeDeep = Color(0xFF9ED00F);
  static const Color onLime = Color(0xFF10120A);

  // Ink
  static const Color ink = Color(0xFF10120A);
  static const Color inkSoft = Color(0xFF1D1F14);

  // Surfaces
  static const Color paper = Color(0xFFFFFFFF);
  static const Color screen = Color(0xFFF6F7F2);
  static const Color chip = Color(0xFFEFF1E9);

  // Lines
  static const Color line = Color(0xFFE6E8DF);
  static const Color lineSoft = Color(0xFFEEF0E8);

  // Text
  static const Color text = Color(0xFF15170D);
  static const Color text2 = Color(0xFF74786A);
  static const Color text3 = Color(0xFFA4A89A);

  // Status
  static const Color stOpen = Color(0xFF7CB80B);
  static const Color stProgress = Color(0xFF3B82F6);
  static const Color stReview = Color(0xFFE0A52E);
  static const Color stDone = Color(0xFF23A95E);
  static const Color stDispute = Color(0xFFE5654B);
  static const Color stCancel = Color(0xFF9AA08F);

  static const Color star = Color(0xFFF2B616);

  // ─── Legacy aliases (deprecated) ───────────────────────────────────────────
  static const Color primary = ink;
  static const Color primaryDark = inkSoft;
  static const Color secondary = stDone;
  static const Color error = stDispute;
  static const Color warning = stReview;
  static const Color background = screen;
  static const Color surface = paper;
  static const Color textPrimary = text;
  static const Color textSecondary = text2;
  static const Color cardBackground = chip;
  static const Color lightBlueTint = chip;
}
