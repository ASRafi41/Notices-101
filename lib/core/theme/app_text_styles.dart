import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Text style tokens for the app.
class AppTextStyles {
  static TextStyle get lightHeadlineMedium => TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    color: AppColors.lightOnSurface,
  );

  static TextStyle get lightTitleLarge => TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w500,
    color: AppColors.lightOnSurface,
  );

  static TextStyle get lightBodyMedium => TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.lightOnSurface,
  );

  static TextStyle get lightBodySmall => TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.readTextLight,
  );

  static TextStyle get darkHeadlineMedium => TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    color: AppColors.darkOnSurface,
  );

  static TextStyle get darkTitleLarge => TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w500,
    color: AppColors.darkOnSurface,
  );

  static TextStyle get darkBodyMedium => TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.darkOnSurface,
  );

  static TextStyle get darkBodySmall => TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.readTextDark,
  );
}
