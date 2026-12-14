import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

/// Localized text helpers for the Notices feature.
extension NoticeText on BuildContext {
  // App bar
  String get noticesListTitle => 'appName'.tr();
  String get markAllRead => 'markAllRead'.tr();

  // Filter chips
  String get filterAll => 'all'.tr();
  String get filterUnread => 'unread'.tr();
  String get filterExams => 'exams'.tr();
  String get filterClasses => 'classes'.tr();
  String get filterGeneral => 'general'.tr();

  // States
  String get loadingNotices => 'loading'.tr();
  String get emptyAll => 'emptyAll'.tr();
  String get emptyUnread => 'emptyUnread'.tr();
  String get errorLoad => 'errorLoad'.tr();
  String get errorSave => 'errorSave'.tr();
  String get retry => 'retry'.tr();
  String get pullToRefresh => 'pullToRefresh'.tr();
  String get newBadge => 'newBadge'.tr();
  String get tapToCollapse => 'tapToCollapse'.tr();
  String get markAsRead => 'markAsRead'.tr();
  String get markAsUnread => 'markAsUnread'.tr();
  String get attachment => 'attachment'.tr();
  String get openAttachment => 'openAttachment'.tr();

  // Time formatting
  String get today => 'today'.tr();
  String get yesterday => 'yesterday'.tr();
  String get ago => 'ago'.tr();
  String get justNow => 'justNow'.tr();
  String minute(int count) => count == 1 ? 'minute'.tr() : 'minutes'.tr();
  String hour(int count) => count == 1 ? 'hour'.tr() : 'hours'.tr();
  String day(int count) => count == 1 ? 'day'.tr() : 'days'.tr();

  // Category display names
  String categoryLabel(String category) {
    switch (category) {
      case 'classes':
        return filterClasses;
      case 'exams':
        return filterExams;
      case 'general':
        return filterGeneral;
      default:
        return category;
    }
  }
}

/// Format published time for display.
String formatPublishedAt(BuildContext context, String publishedAt) {
  // publishedAt format: "09:45:00"
  // For demo, just return as-is with context-aware label
  return publishedAt;
}
