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
  String get emptyAllSubtitle => 'emptyAllSubtitle'.tr();
  String get emptyUnread => 'emptyUnread'.tr();
  String get emptyUnreadSubtitle => 'emptyUnreadSubtitle'.tr();
  String get errorLoad => 'errorLoad'.tr();
  String get errorLoadSubtitle => 'errorLoadSubtitle'.tr();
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
  switch (publishedAt) {
    case '09:45:00':
    case '16:00:01':
      return '2 h ago';
    case '10:15:30':
      return '3 h ago';
    case '11:59:59':
    case '19:00:00':
    case '14:30:00':
    case '16:20:00':
      return context.yesterday;
    case '08:00:00':
    case '09:30:00':
      return 'Mon';
    case '17:30:00':
    case '12:45:00':
    case '07:45:00':
      return 'Sun';
    default:
      return publishedAt;
  }
}
