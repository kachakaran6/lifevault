import 'package:flutter/material.dart';

/// Semantic spacing, radius, and sizing tokens aligned with LifeVault_BrandKit.
/// Base unit: 4 px; preferred steps: 4, 8, 12, 16, 24, 32, 40.
abstract final class AppTokens {
  static const double space4 = 4;
  static const double space8 = 8;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space20 = 20;
  static const double space24 = 24;
  static const double space32 = 32;
  static const double space40 = 40;

  static const double gutter = 20;
  static const double cardPadding = 16;
  static const double sectionGap = 24;

  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;

  /// Accessible touch target minimums per BrandKit & WCAG.
  static const double minTouchTarget = 48;
  static const double emergencyButtonHeight = 56;

  // BrandKit Human Warmth & Care fixed semantic colors.
  static const Color brandNavy = Color(0xFF0F4C81);
  static const Color brandBlue = Color(0xFF2D7DD2);
  static const Color careGreen = Color(0xFF15803D);
  static const Color careGreenLight = Color(0xFFDCFCE7);
  static const Color emergencyRed = Color(0xFFDC2626);
  static const Color emergencyRedBright = Color(0xFFEF4444);
  static const Color emergencyRedContainerLight = Color(0xFFFEE2E2);
  static const Color emergencyRedContainerDark = Color(0xFF450A0A);
  static const Color warningAmber = Color(0xFFB45309);
  static const Color warningAmberContainerLight = Color(0xFFFEF3C7);
  static const Color warningAmberContainerDark = Color(0xFF451A03);

  // Neutral surfaces
  static const Color lightBackground = Color(0xFFF7FAFF);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightPrimaryText = Color(0xFF0F172A);
  static const Color lightSecondaryText = Color(0xFF475569);

  static const Color darkBackground = Color(0xFF0B1120);
  static const Color darkSurface = Color(0xFF111827);
  static const Color darkSurfaceElevated = Color(0xFF1E293B);
  static const Color darkBorder = Color(0xFF334155);
  static const Color darkPrimaryText = Color(0xFFF8FAFC);
  static const Color darkSecondaryText = Color(0xFFCBD5E1);
}
