import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Text style tokens for the app.
/// Uses NotoSans for English and NotoSansBengali for Bangla.
class AppTextStyles {
  // Font families
  static const String englishFont = 'NotoSans';
  static const String banglaFont = 'NotoSansBengali';

  // Light theme text styles
  static TextStyle get lightHeadlineMedium => TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: AppColors.lightOnSurface,
        fontFamily: englishFont,
      );

  static TextStyle get lightTitleLarge => TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w500,
        color: AppColors.lightOnSurface,
        fontFamily: englishFont,
      );

  static TextStyle get lightBodyMedium => TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: AppColors.lightOnSurface,
        fontFamily: englishFont,
      );

  static TextStyle get lightBodySmall => TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: AppColors.readTextLight,
        fontFamily: englishFont,
      );

  // Bangla variants for light theme
  static TextStyle get lightHeadlineMediumBn => TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: AppColors.lightOnSurface,
        fontFamily: banglaFont,
      );

  static TextStyle get lightTitleLargeBn => TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w500,
        color: AppColors.lightOnSurface,
        fontFamily: banglaFont,
      );

  static TextStyle get lightBodyMediumBn => TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: AppColors.lightOnSurface,
        fontFamily: banglaFont,
      );

  static TextStyle get lightBodySmallBn => TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: AppColors.readTextLight,
        fontFamily: banglaFont,
      );

  // Dark theme text styles
  static TextStyle get darkHeadlineMedium => TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: AppColors.darkOnSurface,
        fontFamily: englishFont,
      );

  static TextStyle get darkTitleLarge => TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w500,
        color: AppColors.darkOnSurface,
        fontFamily: englishFont,
      );

  static TextStyle get darkBodyMedium => TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: AppColors.darkOnSurface,
        fontFamily: englishFont,
      );

  static TextStyle get darkBodySmall => TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: AppColors.readTextDark,
        fontFamily: englishFont,
      );

  // Bangla variants for dark theme
  static TextStyle get darkHeadlineMediumBn => TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: AppColors.darkOnSurface,
        fontFamily: banglaFont,
      );

  static TextStyle get darkTitleLargeBn => TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w500,
        color: AppColors.darkOnSurface,
        fontFamily: banglaFont,
      );

  static TextStyle get darkBodyMediumBn => TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: AppColors.darkOnSurface,
        fontFamily: banglaFont,
      );

  static TextStyle get darkBodySmallBn => TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: AppColors.readTextDark,
        fontFamily: banglaFont,
      );
}
