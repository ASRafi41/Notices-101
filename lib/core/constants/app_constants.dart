import 'package:flutter/material.dart';

/// Centralized constants used across the app.
class AppConstants {
  /// App name and version
  static const String appName = 'Notice 101';
  static const String appVersion = '1.0.0';

  /// Suggested palette from brief
  static const Color primary = Color(0xFF0891B2);
  static const Color secondary = Color(0xFFE6F6FA);
  static const Color darkSurface = Color(0xFF0F2530);
  static const Color error = Color(0xFFE5484D);

  /// Category labels
  static const Map<String, String> categoryLabels = {
    'classes': 'Classes',
    'exams': 'Exams',
    'general': 'General',
  };
}
