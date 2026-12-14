import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/notice_notifier.dart';
import '../providers/notice_state.dart';

/// Listens to NoticeState for transient write errors and displays a localized
/// SnackBar with a Retry action without replacing the notice list.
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
          prevData.failedNoticeId == data.failedNoticeId;
      if (isSameEvent) return;

      final retryActionKey = data.retryAction;
      final failedNoticeId = data.failedNoticeId;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(messageKey.tr()),
            action: retryActionKey != null
                ? SnackBarAction(
                    label: retryActionKey.tr(),
                    onPressed: () =>
                        _handleRetry(ref, retryActionKey, failedNoticeId),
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

  void _handleRetry(
    WidgetRef ref,
    String retryAction,
    String? failedNoticeId,
  ) {
    final notifier = ref.read(noticeProvider.notifier);
    switch (retryAction) {
      case 'retryMarkRead':
        if (failedNoticeId != null) {
          notifier.retryMarkAsRead(failedNoticeId);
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
