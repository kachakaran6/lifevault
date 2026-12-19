import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifevault/core/theme/app_theme.dart';
import 'package:lifevault/core/theme/app_tokens.dart';

double _relativeLuminance(Color c) {
  double linear(double channel) => channel <= 0.03928
      ? channel / 12.92
      : pow((channel + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * linear(c.r) + 0.7152 * linear(c.g) + 0.0722 * linear(c.b);
}

double _contrastRatio(Color a, Color b) {
  final l1 = _relativeLuminance(a);
  final l2 = _relativeLuminance(b);
  final hi = max(l1, l2);
  final lo = min(l1, l2);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test(
    'All 5 accent palettes meet WCAG AA contrast (>= 4.5:1) in Light & Dark',
    () {
      for (final accent in AppAccentId.values) {
        for (final brightness in Brightness.values) {
          final theme = AppTheme.build(brightness: brightness, accent: accent);
          final scheme = theme.colorScheme;

          final onSurfaceRatio = _contrastRatio(
            scheme.onSurface,
            scheme.surface,
          );
          expect(
            onSurfaceRatio,
            greaterThanOrEqualTo(4.5),
            reason:
                '${accent.id} $brightness onSurface/surface contrast too low',
          );

          final primaryRatio = _contrastRatio(scheme.onPrimary, scheme.primary);
          expect(
            primaryRatio,
            greaterThanOrEqualTo(4.5),
            reason:
                '${accent.id} $brightness onPrimary/primary contrast too low',
          );

          final containerRatio = _contrastRatio(
            scheme.onPrimaryContainer,
            scheme.primaryContainer,
          );
          expect(
            containerRatio,
            greaterThanOrEqualTo(4.5),
            reason:
                '${accent.id} $brightness onPrimaryContainer/primaryContainer contrast too low',
          );
        }
      }
    },
  );

  test(
    'Emergency CTA white-on-red contrast meets WCAG AA large text (>= 4.5:1)',
    () {
      final ratio = _contrastRatio(Colors.white, AppTokens.emergencyRed);
      expect(ratio, greaterThanOrEqualTo(4.5));
    },
  );
}
