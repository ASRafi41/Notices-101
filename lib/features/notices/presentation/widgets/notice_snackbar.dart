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
      final isSameEvent = prevData != null &&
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
      final isUndo = actionKey == 'undo';
      final theme = Theme.of(context);

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: isUndo ? theme.colorScheme.inverseSurface : null,
            content: Text(
              messageKey.tr(),
              style: isUndo
                  ? theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onInverseSurface,
                    )
                  : null,
            ),
            action: actionKey != null
                ? SnackBarAction(
                    label: actionKey.tr(),
                    textColor: isUndo ? theme.colorScheme.inversePrimary : null,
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
            behavior: SnackBarBehavior.floating,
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
