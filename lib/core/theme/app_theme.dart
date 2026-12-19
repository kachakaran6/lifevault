import 'package:flutter/material.dart';
import 'app_tokens.dart';

/// Five user-selectable accessible accent palettes (THEMES.md / ADR-007).
/// Emergency Mode ignores the selected accent and always uses high-contrast red.
enum AppAccentId {
  ocean(
    id: 'ocean',
    label: 'Ocean',
    description: 'LifeVault BrandKit blue',
    lightPrimary: Color(0xFF0F4C81),
    lightSecondary: Color(0xFF2D7DD2),
    lightContainer: Color(0xFFEAF3FC),
    lightOnContainer: Color(0xFF0F4C81),
    darkPrimary: Color(0xFF60A5FA),
    darkSecondary: Color(0xFF93C5FD),
    darkContainer: Color(0xFF172554),
    darkOnContainer: Color(0xFFDBEAFE),
  ),
  forest(
    id: 'forest',
    label: 'Forest',
    description: 'Calm botanical green',
    lightPrimary: Color(0xFF166534),
    lightSecondary: Color(0xFF15803D),
    lightContainer: Color(0xFFDCFCE7),
    lightOnContainer: Color(0xFF14532D),
    darkPrimary: Color(0xFF4ADE80),
    darkSecondary: Color(0xFF86EFAC),
    darkContainer: Color(0xFF052E16),
    darkOnContainer: Color(0xFFDCFCE7),
  ),
  plum(
    id: 'plum',
    label: 'Plum',
    description: 'Deep warm violet',
    lightPrimary: Color(0xFF6B21A8),
    lightSecondary: Color(0xFF7E22CE),
    lightContainer: Color(0xFFF3E8FF),
    lightOnContainer: Color(0xFF581C87),
    darkPrimary: Color(0xFFC084FC),
    darkSecondary: Color(0xFFD8B4FE),
    darkContainer: Color(0xFF3B0764),
    darkOnContainer: Color(0xFFF3E8FF),
  ),
  ember(
    id: 'ember',
    label: 'Ember',
    description: 'Warm terracotta amber',
    lightPrimary: Color(0xFF9A3412),
    lightSecondary: Color(0xFFC2410C),
    lightContainer: Color(0xFFFFEDD5),
    lightOnContainer: Color(0xFF7C2D12),
    darkPrimary: Color(0xFFFB923C),
    darkSecondary: Color(0xFFFDBA74),
    darkContainer: Color(0xFF431407),
    darkOnContainer: Color(0xFFFFEDD5),
  ),
  slate(
    id: 'slate',
    label: 'Slate',
    description: 'Quiet neutral charcoal',
    lightPrimary: Color(0xFF334155),
    lightSecondary: Color(0xFF475569),
    lightContainer: Color(0xFFE2E8F0),
    lightOnContainer: Color(0xFF0F172A),
    darkPrimary: Color(0xFFCBD5E1),
    darkSecondary: Color(0xFF94A3B8),
    darkContainer: Color(0xFF1E293B),
    darkOnContainer: Color(0xFFF1F5F9),
  );

  const AppAccentId({
    required this.id,
    required this.label,
    required this.description,
    required this.lightPrimary,
    required this.lightSecondary,
    required this.lightContainer,
    required this.lightOnContainer,
    required this.darkPrimary,
    required this.darkSecondary,
    required this.darkContainer,
    required this.darkOnContainer,
  });

  final String id;
  final String label;
  final String description;
  final Color lightPrimary;
  final Color lightSecondary;
  final Color lightContainer;
  final Color lightOnContainer;
  final Color darkPrimary;
  final Color darkSecondary;
  final Color darkContainer;
  final Color darkOnContainer;

  static AppAccentId fromId(String? id) {
    return AppAccentId.values.firstWhere(
      (a) => a.id == id,
      orElse: () => AppAccentId.ocean,
    );
  }
}

enum AppThemePreference {
  system('system', 'System'),
  light('light', 'Light'),
  dark('dark', 'Dark');

  const AppThemePreference(this.id, this.label);
  final String id;
  final String label;

  ThemeMode toThemeMode() => switch (this) {
    AppThemePreference.system => ThemeMode.system,
    AppThemePreference.light => ThemeMode.light,
    AppThemePreference.dark => ThemeMode.dark,
  };

  static AppThemePreference fromId(String? id) {
    return AppThemePreference.values.firstWhere(
      (t) => t.id == id,
      orElse: () => AppThemePreference.system,
    );
  }
}

/// Builds accessible light and dark ThemeData using BrandKit typography & spacing.
abstract final class AppTheme {
  static ThemeData build({
    required Brightness brightness,
    required AppAccentId accent,
  }) {
    final isDark = brightness == Brightness.dark;

    final primary = isDark ? accent.darkPrimary : accent.lightPrimary;
    final secondary = isDark ? accent.darkSecondary : accent.lightSecondary;
    final primaryContainer = isDark
        ? accent.darkContainer
        : accent.lightContainer;
    final onPrimaryContainer = isDark
        ? accent.darkOnContainer
        : accent.lightOnContainer;
    final onPrimary = isDark ? const Color(0xFF0B1120) : Colors.white;
    final background = isDark
        ? AppTokens.darkBackground
        : AppTokens.lightBackground;
    final surface = isDark ? AppTokens.darkSurface : AppTokens.lightSurface;
    final surfaceContainer = isDark
        ? AppTokens.darkSurfaceElevated
        : const Color(0xFFF1F5F9);
    final border = isDark ? AppTokens.darkBorder : AppTokens.lightBorder;
    final onSurface = isDark
        ? AppTokens.darkPrimaryText
        : AppTokens.lightPrimaryText;
    final onSurfaceVariant = isDark
        ? AppTokens.darkSecondaryText
        : AppTokens.lightSecondaryText;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: primaryContainer,
      onPrimaryContainer: onPrimaryContainer,
      secondary: secondary,
      onSecondary: onPrimary,
      secondaryContainer: primaryContainer,
      onSecondaryContainer: onPrimaryContainer,
      tertiary: AppTokens.careGreen,
      onTertiary: Colors.white,
      error: isDark ? const Color(0xFFF87171) : AppTokens.emergencyRed,
      onError: isDark ? const Color(0xFF450A0A) : Colors.white,
      errorContainer: isDark
          ? AppTokens.emergencyRedContainerDark
          : AppTokens.emergencyRedContainerLight,
      onErrorContainer: isDark
          ? const Color(0xFFFECACA)
          : const Color(0xFF7F1D1D),
      surface: surface,
      onSurface: onSurface,
      onSurfaceVariant: onSurfaceVariant,
      outline: border,
      outlineVariant: border,
      surfaceContainerLowest: background,
      surfaceContainerLow: surface,
      surfaceContainer: surfaceContainer,
      surfaceContainerHigh: isDark
          ? const Color(0xFF273449)
          : const Color(0xFFE2E8F0),
      surfaceContainerHighest: isDark
          ? const Color(0xFF334155)
          : const Color(0xFFCBD5E1),
    );

    final textTheme = TextTheme(
      displayLarge: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.15,
        color: onSurface,
      ),
      headlineMedium: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: onSurface,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.30,
        color: onSurface,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.40,
        color: onSurface,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.50,
        color: onSurface,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: onSurfaceVariant,
      ),
      labelLarge: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.20,
        color: onSurface,
      ),
      labelSmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.35,
        color: onSurfaceVariant,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        shape: Border(bottom: BorderSide(color: border, width: 1)),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          side: BorderSide(color: border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space16,
          vertical: AppTokens.space12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          borderSide: BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          borderSide: BorderSide(color: colorScheme.error),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(0, AppTokens.minTouchTarget),
          backgroundColor: primary,
          foregroundColor: onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, AppTokens.minTouchTarget),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, AppTokens.minTouchTarget),
          side: BorderSide(color: border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(
            AppTokens.minTouchTarget,
            AppTokens.minTouchTarget,
          ),
        ),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? primary : onSurfaceVariant,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        ),
      ),
    );
  }
}
