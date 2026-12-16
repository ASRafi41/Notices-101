import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_text_styles.dart';

/// App theme configuration with light and dark mode support.
class AppTheme {
  static ThemeData light = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: AppColors.lightBackground,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.lightBackground,
      foregroundColor: AppColors.lightOnSurface,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: AppTextStyles.lightHeadlineMedium,
    ),
    cardTheme: CardThemeData(
      color: AppColors.lightSurface,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.md),
      ),
      margin: const EdgeInsets.all(AppSpacing.sm),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.secondary,
      selectedColor: AppColors.primary,
      labelStyle: AppTextStyles.lightBodyMedium,
      secondaryLabelStyle: AppTextStyles.lightBodyMedium.copyWith(
        color: Colors.white,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.xl),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
    ),
    textTheme: TextTheme(
      headlineMedium: AppTextStyles.lightHeadlineMedium,
      titleLarge: AppTextStyles.lightTitleLarge,
      bodyMedium: AppTextStyles.lightBodyMedium,
      bodySmall: AppTextStyles.lightBodySmall,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.darkSurface,
      contentTextStyle: AppTextStyles.darkBodyMedium.copyWith(
        color: Colors.white,
      ),
      actionTextColor: const Color(0xFFF59E0B),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.md),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: AppColors.lightOnSurface.withValues(alpha: 0.12),
      thickness: 1,
      space: AppSpacing.md,
    ),
  );

  static ThemeData dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.dark,
      surface: AppColors.darkSurfaceColor,
      onSurface: AppColors.darkOnSurface,
    ),
    scaffoldBackgroundColor: AppColors.darkBackground,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.darkBackground,
      foregroundColor: AppColors.darkOnSurface,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: AppTextStyles.darkHeadlineMedium,
    ),
    cardTheme: CardThemeData(
      color: AppColors.darkSurfaceColor,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.md),
      ),
      margin: const EdgeInsets.all(AppSpacing.sm),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: const Color(0xFF1C3A48),
      selectedColor: AppColors.primary,
      labelStyle: AppTextStyles.darkBodyMedium,
      secondaryLabelStyle: AppTextStyles.darkBodyMedium.copyWith(
        color: Colors.white,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.xl),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
    ),
    textTheme: TextTheme(
      headlineMedium: AppTextStyles.darkHeadlineMedium,
      titleLarge: AppTextStyles.darkTitleLarge,
      bodyMedium: AppTextStyles.darkBodyMedium,
      bodySmall: AppTextStyles.darkBodySmall,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.darkSurfaceColor,
      contentTextStyle: AppTextStyles.darkBodyMedium.copyWith(
        color: Colors.white,
      ),
      actionTextColor: const Color(0xFFF59E0B),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.md),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: AppColors.darkOnSurface.withValues(alpha: 0.12),
      thickness: 1,
      space: AppSpacing.md,
    ),
  );
}
