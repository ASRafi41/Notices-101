import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/notice_notifier.dart';
import '../providers/notice_state.dart';

/// Listens to NoticeState for transient notifications (undo or write errors)
/// and displays a localized SnackBar without replacing the notice list.
class NoticeSnackbar extends ConsumerWidget {
  final Widget child;

  const NoticeSnackbar({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<NoticeState>(noticeProvider, (previous, next) {
      final data = next.asData;
      final messageKey = data?.snackbarMessage;
      if (data == null || messageKey == null) return;

      final prevData = previous?.asData;
      final isSameEvent =
          prevData != null &&
          prevData.snackbarMessage == messageKey &&
          prevData.snackbarFailure == data.snackbarFailure &&
          prevData.failedNoticeId == data.failedNoticeId &&
          prevData.undoNoticeId == data.undoNoticeId &&
          prevData.undoPreviousIsRead == data.undoPreviousIsRead;
      if (isSameEvent) return;

      final actionKey = data.retryAction;
      final failedNoticeId = data.failedNoticeId;
      final undoNoticeId = data.undoNoticeId;
      final undoPreviousIsRead = data.undoPreviousIsRead;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF0F2530),
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            content: Text(
              messageKey.tr(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
            action: actionKey != null
                ? SnackBarAction(
                    label: actionKey.tr(),
                    textColor: const Color(0xFFF59E0B),
                    onPressed: () => _handleAction(
                      ref,
                      actionKey,
                      failedNoticeId: failedNoticeId,
                      undoNoticeId: undoNoticeId,
                      undoPreviousIsRead: undoPreviousIsRead,
                    ),
                  )
                : null,
            duration: const Duration(seconds: 4),
          ),
        );

      Future.microtask(() {
        if (context.mounted) {
          ref.read(noticeProvider.notifier).clearSnackbar();
        }
      });
    });

    return child;
  }

  void _handleAction(
    WidgetRef ref,
    String actionKey, {
    String? failedNoticeId,
    String? undoNoticeId,
    bool? undoPreviousIsRead,
  }) {
    final notifier = ref.read(noticeProvider.notifier);
    switch (actionKey) {
      case 'undo':
        if (undoNoticeId != null && undoPreviousIsRead != null) {
          notifier.undoReadToggle(undoNoticeId, undoPreviousIsRead);
        }
        break;
      case 'retryMarkRead':
        if (failedNoticeId != null) {
          notifier.retryMarkAsRead(failedNoticeId);
        } else {
          notifier.retry();
        }
        break;
      case 'retryMarkUnread':
        if (failedNoticeId != null) {
          notifier.retryMarkAsUnread(failedNoticeId);
        } else {
          notifier.retry();
        }
        break;
      case 'retryMarkAllRead':
        notifier.retryMarkAllAsRead();
        break;
      default:
        notifier.retry();
    }
  }
}
