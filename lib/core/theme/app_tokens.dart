import 'package:flutter/material.dart';

/// Central design tokens for LifeVault UI (8dp grid, flat minimalist style).
/// Never use font sizes below 14sp. Never use gradients or heavy shadows.
abstract final class AppTokens {
  // 8dp spacing grid
  static const double space4 = 4;
  static const double space8 = 8;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space20 = 20;
  static const double space24 = 24;
  static const double space32 = 32;
  static const double space40 = 40;

  // Standard layout dimensions
  static const double screenPadding = 16;
  static const double gutter = 16;
  static const double cardPadding = 16;
  static const double cardGap = 12;
  static const double sectionGap = 24;

  // Corner radii
  static const double radiusSm = 10;
  static const double radiusMd = 14;
  static const double radiusLg = 16;

  // Accessible touch targets & CTA heights
  static const double minTouchTarget = 48;
  static const double primaryButtonHeight = 56;
  static const double emergencyButtonHeight = 72;
  static const double emergencyActionHeight = 56;

  // Semantic colors — red ONLY for Emergency, green ONLY for success/saved
  static const Color brandNavy = Color(0xFF0F4C81);
  static const Color brandBlue = Color(0xFF1D64B0);
  static const Color careGreen = Color(0xFF15803D);
  static const Color careGreenLight = Color(0xFFDCFCE7);
  static const Color emergencyRed = Color(0xFFC81E1E);
  static const Color emergencyRedBright = Color(0xFFDC2626);
  static const Color emergencyRedContainerLight = Color(0xFFFEE2E2);
  static const Color emergencyRedContainerDark = Color(0xFF450A0A);

  // Flat light palette (white cards on very light grey-blue background)
  static const Color lightBackground = Color(0xFFF2F5F9);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFD5DDE8);
  static const Color lightPrimaryText = Color(0xFF111827);
  static const Color lightSecondaryText = Color(0xFF374151);

  // Flat dark palette (high contrast, not washed-out)
  static const Color darkBackground = Color(0xFF0C1220);
  static const Color darkSurface = Color(0xFF151E2E);
  static const Color darkSurfaceElevated = Color(0xFF1E293B);
  static const Color darkBorder = Color(0xFF334155);
  static const Color darkPrimaryText = Color(0xFFF8FAFC);
  static const Color darkSecondaryText = Color(0xFFCBD5E1);
}
