import 'package:flutter/material.dart';

/// Semantic color tokens for the app.
/// Suggested palette from brief: #0891B2 #E6F6FA #0F2530 #E5484D
class AppColors {
  // Palette colors
  static const Color primary = Color(0xFF0891B2);
  static const Color secondary = Color(0xFFE6F6FA);
  static const Color darkSurface = Color(0xFF0F2530);
  static const Color error = Color(0xFFE5484D);

  // Light theme
  static const Color lightBackground = Color(0xFFF8FAFF);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightOnSurface = Color(0xFF0F2530);
  static const Color lightOnBackground = Color(0xFF0F2530);

  // Dark theme
  static const Color darkBackground = Color(0xFF0891B2);
  static const Color darkSurfaceColor = Color(0xFF0F2530);
  static const Color darkOnSurface = Color(0xFFE6F6FA);
  static const Color darkOnBackground = Color(0xFFFFFFFF);

  // Unread indicator (visible in both themes)
  static const Color unreadIndicatorLight = Color(0xFF0891B2);
  static const Color unreadIndicatorDark = Color(0xFFE6F6FA);

  // Read/faded text
  static const Color readTextLight = Color(0xFF6B7280);
  static const Color readTextDark = Color(0xFF9CA3AF);
}
