import 'package:flutter/material.dart';

/// Central design tokens for LifeVault UI (4dp/8dp grid aligned with LifeVault BrandKit).
/// Minimum readable text size is 14sp. High contrast, zero decorative clutter.
abstract final class AppTokens {
  // 4dp / 8dp spacing grid
  static const double space4 = 4;
  static const double space8 = 8;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space20 = 20;
  static const double space24 = 24;
  static const double space32 = 32;
  static const double space40 = 40;

  // Standard layout dimensions
  static const double screenPadding = 20;
  static const double gutter = 20;
  static const double cardPadding = 16;
  static const double cardGap = 12;
  static const double sectionGap = 24;

  // Corner radii
  static const double radiusSm = 10;
  static const double radiusMd = 14;
  static const double radiusLg = 16;
  static const double radiusXl = 22;

  // Accessible touch targets & CTA heights
  static const double minTouchTarget = 48;
  static const double primaryButtonHeight = 54;
  static const double emergencyButtonHeight = 76;
  static const double emergencyActionHeight = 56;
  static const double iconBadgeSize = 42;

  // Brand & Semantic colors — red ONLY for Emergency, green ONLY for care/saved
  static const Color brandNavy = Color(0xFF0F4C81);
  static const Color brandBlue = Color(0xFF2D7DD2);
  static const Color brandBlueAccessible = Color(0xFF1D64B0);
  static const Color mutedBlue = Color(0xFFEAF3FC);

  static const Color careGreen = Color(0xFF15803D);
  static const Color careGreenBright = Color(0xFF22C55E);
  static const Color careGreenLight = Color(0xFFDCFCE7);
  static const Color careGreenDark = Color(0xFF052E16);

  static const Color amberWarn = Color(0xFFB45309);
  static const Color amberWarnLight = Color(0xFFFEF3C7);
  static const Color amberWarnDark = Color(0xFF451A03);

  static const Color emergencyRed = Color(0xFFC81E1E);
  static const Color emergencyRedBright = Color(0xFFDC2626);
  static const Color emergencyRedContainerLight = Color(0xFFFEE2E2);
  static const Color emergencyRedContainerDark = Color(0xFF450A0A);

  // Light palette (BrandKit Human Warmth & Care: crisp white cards on #F7FAFF)
  static const Color lightBackground = Color(0xFFF7FAFF);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceSubtle = Color(0xFFEFF5FC);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightPrimaryText = Color(0xFF0F172A);
  static const Color lightSecondaryText = Color(0xFF475569);

  // Dark palette (deep navy-slate surfaces, high contrast)
  static const Color darkBackground = Color(0xFF0B111E);
  static const Color darkSurface = Color(0xFF131C2E);
  static const Color darkSurfaceElevated = Color(0xFF1B273D);
  static const Color darkBorder = Color(0xFF2C3B55);
  static const Color darkPrimaryText = Color(0xFFF8FAFC);
  static const Color darkSecondaryText = Color(0xFFCBD5E1);
}
