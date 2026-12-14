import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_fonts/google_fonts.dart';
import 'package:karierhub/core/theme/app_colors.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:material_ui/material_ui.dart';

/// Provides role-specific Light and Dark themes for KarierHub.
///
/// Themes are cached lazily so switching views or reading tokens never rebuilds
/// [ThemeData] or re-triggers font loading work.
class AppTheme {
  const AppTheme._();

  static ThemeData? _applicantTheme;
  static ThemeData? _hrdTheme;
  static ThemeData? _superAdminTheme;

  /// Light Mode theme for Pelamar (Teal `#0D7A72`).
  static ThemeData get applicantTheme => _applicantTheme ??= _buildLightTheme(
        primary: AppColors.applicantPrimary,
        primaryContainer: AppColors.applicantPrimaryContainer,
        onPrimaryContainer: AppColors.applicantOnPrimaryContainer,
      );

  /// Light Mode theme for HRD (Green `#1E7E45`).
  static ThemeData get hrdTheme => _hrdTheme ??= _buildLightTheme(
        primary: AppColors.hrdPrimary,
        primaryContainer: AppColors.hrdPrimaryContainer,
        onPrimaryContainer: AppColors.hrdOnPrimaryContainer,
      );

  /// Dark Mode theme for Super Admin (`#0B1120` bg, `#111827` card, `#F59E0B` accent).
  static ThemeData get superAdminTheme =>
      _superAdminTheme ??= _buildSuperAdminTheme();

  static TextTheme _buildTextTheme(
    TextTheme base, {
    required Color textColor,
  }) {
    // On Flutter Web, avoid multi-weight runtime HTTP TTF fetches that stall
    // first paint and trigger repeated CanvasKit relayouts.
    if (kIsWeb) {
      return base.apply(
        fontFamily: 'Segoe UI',
        fontFamilyFallback: const [
          'Plus Jakarta Sans',
          'Inter',
          'Roboto',
          'sans-serif',
        ],
        bodyColor: textColor,
        displayColor: textColor,
      );
    }

    return GoogleFonts.plusJakartaSansTextTheme(base).apply(
      bodyColor: textColor,
      displayColor: textColor,
    );
  }

  static ThemeData _buildSuperAdminTheme() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
    );

    final colorScheme = const ColorScheme.dark(
      primary: AppColors.superAdminAccent,
      onPrimary: AppColors.superAdminOnAccent,
      primaryContainer: AppColors.superAdminAccentContainer,
      onPrimaryContainer: AppColors.superAdminAccent,
      secondary: AppColors.superAdminAccent,
      onSecondary: AppColors.superAdminOnAccent,
      surface: AppColors.superAdminCard,
      onSurface: AppColors.superAdminTextPrimary,
      onSurfaceVariant: AppColors.superAdminTextSecondary,
      surfaceContainerHighest: AppColors.superAdminSurfaceVariant,
      outline: AppColors.superAdminBorder,
      error: AppColors.errorDark,
    );

    final textTheme = _buildTextTheme(
      base.textTheme,
      textColor: AppColors.superAdminTextPrimary,
    );

    return base.copyWith(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.superAdminBackground,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.superAdminCard,
        foregroundColor: AppColors.superAdminTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.superAdminTextPrimary,
        ),
        shape: const Border(
          bottom: BorderSide(color: AppColors.superAdminBorder),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.superAdminCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.superAdminBorder),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.superAdminAccent,
          foregroundColor: AppColors.superAdminOnAccent,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.superAdminTextPrimary,
          side: const BorderSide(color: AppColors.superAdminBorder),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.superAdminSurfaceVariant,
        labelStyle: textTheme.labelMedium?.copyWith(
          color: AppColors.superAdminTextPrimary,
        ),
        side: const BorderSide(color: AppColors.superAdminBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.superAdminBorder,
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.superAdminSurfaceVariant,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.superAdminTextPrimary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.superAdminBorder),
        ),
        elevation: 6,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.superAdminSurfaceVariant,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.superAdminBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.superAdminBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: AppColors.superAdminAccent,
            width: 1.6,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.errorDark),
        ),
      ),
    );
  }

  /// Resolves the appropriate [ThemeData] for a given [UserRole].
  static ThemeData forRole(UserRole role) {
    return switch (role) {
      UserRole.applicant => applicantTheme,
      UserRole.hrd => hrdTheme,
      UserRole.superAdmin => superAdminTheme,
    };
  }

  static ThemeData _buildLightTheme({
    required Color primary,
    required Color primaryContainer,
    required Color onPrimaryContainer,
  }) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
    );

    final colorScheme = ColorScheme.light(
      primary: primary,
      onPrimary: Colors.white,
      primaryContainer: primaryContainer,
      onPrimaryContainer: onPrimaryContainer,
      secondary: primary,
      onSecondary: Colors.white,
      surface: AppColors.lightCard,
      onSurface: AppColors.lightTextPrimary,
      onSurfaceVariant: AppColors.lightTextSecondary,
      surfaceContainerHighest: AppColors.lightSurfaceVariant,
      outline: AppColors.lightBorder,
      error: AppColors.errorLight,
    );

    final textTheme = _buildTextTheme(
      base.textTheme,
      textColor: AppColors.lightTextPrimary,
    );

    return base.copyWith(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.lightBackground,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.lightCard,
        foregroundColor: AppColors.lightTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.lightTextPrimary,
        ),
        shape: const Border(
          bottom: BorderSide(color: AppColors.lightBorder),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.lightCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.lightBorder),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: BorderSide(color: primary.withValues(alpha: 0.4)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.lightSurfaceVariant,
        labelStyle: textTheme.labelMedium?.copyWith(
          color: AppColors.lightTextPrimary,
        ),
        side: const BorderSide(color: AppColors.lightBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.lightBorder,
        thickness: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.lightBackground,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.errorLight),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: Colors.white,
        unselectedLabelColor: AppColors.lightTextSecondary,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        unselectedLabelStyle: textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
        indicator: BoxDecoration(
          color: primary,
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }
}
