import 'package:flutter/material.dart';

import 'app_tokens.dart';

/// Five user-selectable accessible accent palettes.
/// Red is reserved ONLY for Emergency Mode; accent never encodes clinical meaning.
enum AppAccentId {
  ocean(
    id: 'ocean',
    label: 'Ocean',
    description: 'LifeVault blue',
    lightPrimary: Color(0xFF0F4C81),
    lightSecondary: Color(0xFF1D64B0),
    lightContainer: Color(0xFFEAF3FC),
    lightOnContainer: Color(0xFF0A365D),
    darkPrimary: Color(0xFF7CB8F8),
    darkSecondary: Color(0xFF93C5FD),
    darkContainer: Color(0xFF152946),
    darkOnContainer: Color(0xFFE0EEFF),
  ),
  forest(
    id: 'forest',
    label: 'Forest',
    description: 'Calm green',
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
    description: 'Deep violet',
    lightPrimary: Color(0xFF6B21A8),
    lightSecondary: Color(0xFF7E22CE),
    lightContainer: Color(0xFFF3E8FF),
    lightOnContainer: Color(0xFF4C1D95),
    darkPrimary: Color(0xFFC084FC),
    darkSecondary: Color(0xFFD8B4FE),
    darkContainer: Color(0xFF2E1065),
    darkOnContainer: Color(0xFFF3E8FF),
  ),
  ember(
    id: 'ember',
    label: 'Ember',
    description: 'Warm terracotta',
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
    description: 'Neutral charcoal',
    lightPrimary: Color(0xFF1E293B),
    lightSecondary: Color(0xFF334155),
    lightContainer: Color(0xFFE2E8F0),
    lightOnContainer: Color(0xFF0F172A),
    darkPrimary: Color(0xFFCBD5E1),
    darkSecondary: Color(0xFF94A3B8),
    darkContainer: Color(0xFF1E293B),
    darkOnContainer: Color(0xFFF8FAFC),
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

/// Centralized, high-contrast theme system aligned with LifeVault BrandKit.
/// Minimum text size across the entire app is 14sp.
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
    final onPrimary = isDark ? AppTokens.darkBackground : Colors.white;
    final background = isDark
        ? AppTokens.darkBackground
        : AppTokens.lightBackground;
    final surface = isDark ? AppTokens.darkSurface : AppTokens.lightSurface;
    final surfaceContainer = isDark
        ? AppTokens.darkSurfaceElevated
        : AppTokens.lightSurfaceSubtle;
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
          ? const Color(0xFF23324D)
          : const Color(0xFFE1EAF6),
      surfaceContainerHighest: isDark
          ? const Color(0xFF2E405E)
          : const Color(0xFFD0DCEB),
    );

    // Strictly enforce min 14sp everywhere, with crisp typographic hierarchy.
    final textTheme = TextTheme(
      displayLarge: TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        height: 1.15,
        letterSpacing: -0.5,
        color: onSurface,
      ),
      headlineMedium: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 1.22,
        letterSpacing: -0.35,
        color: onSurface,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 1.25,
        letterSpacing: -0.2,
        color: onSurface,
      ),
      titleMedium: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        height: 1.3,
        letterSpacing: -0.1,
        color: onSurface,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.48,
        color: onSurface,
      ),
      bodyMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: onSurfaceVariant,
      ),
      labelLarge: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.2,
        color: onSurface,
      ),
      labelSmall: TextStyle(
        fontSize: 14,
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
        backgroundColor: background,
        foregroundColor: onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: AppTokens.space4,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: IconThemeData(color: onSurface, size: 24),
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
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: border,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTokens.radiusXl),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusXl),
          side: BorderSide(color: border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        helperMaxLines: 3,
        errorMaxLines: 3,
        labelStyle: TextStyle(fontSize: 15, color: onSurfaceVariant),
        hintStyle: TextStyle(fontSize: 15, color: onSurfaceVariant),
        floatingLabelStyle: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: primary,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space16,
          vertical: AppTokens.space16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          borderSide: BorderSide(color: border, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          borderSide: BorderSide(color: border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          borderSide: BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          borderSide: BorderSide(color: colorScheme.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          borderSide: BorderSide(color: colorScheme.error, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          minimumSize: const Size(0, AppTokens.primaryButtonHeight),
          backgroundColor: primary,
          foregroundColor: onPrimary,
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space20,
            vertical: AppTokens.space12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          minimumSize: const Size(0, AppTokens.primaryButtonHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space20,
            vertical: AppTokens.space12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          elevation: 0,
          minimumSize: const Size(0, AppTokens.primaryButtonHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space20,
            vertical: AppTokens.space12,
          ),
          side: BorderSide(color: isDark ? border : primary, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(
            AppTokens.minTouchTarget,
            AppTokens.minTouchTarget,
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return isDark ? const Color(0xFFE2E8F0) : const Color(0xFF475569);
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return primary;
          }
          return isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1);
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return primary;
          }
          return const Color(0xFF64748B);
        }),
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      listTileTheme: ListTileThemeData(
        titleTextStyle: textTheme.bodyLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
        subtitleTextStyle: textTheme.labelSmall,
        iconColor: onSurfaceVariant,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 1,
        highlightElevation: 2,
        backgroundColor: primary,
        foregroundColor: onPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        ),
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
