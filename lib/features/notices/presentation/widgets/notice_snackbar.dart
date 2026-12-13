import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';

import '../providers/notice_notifier.dart';
import '../providers/notice_state.dart';

/// Consumer widget that watches for error state with snackbar message
/// and shows a localized snackbar with Retry action.
class NoticeSnackbar extends ConsumerStatefulWidget {
  final Widget child;

  const NoticeSnackbar({super.key, required this.child});

  @override
  ConsumerState<NoticeSnackbar> createState() => _NoticeSnackbarState();
}

class _NoticeSnackbarState extends ConsumerState<NoticeSnackbar> {
  String? _lastSnackbarMessage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Watch for error state with snackbar message
    final state = ref.watch(noticeProvider);
    _showSnackbarIfNeeded(state);
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }

  void _showSnackbarIfNeeded(NoticeState state) {
    final errorState = state.asError;
    if (errorState != null && errorState.snackbarMessage != null) {
      final messageKey = errorState.snackbarMessage!;
      final retryActionKey = errorState.retryAction;

      // Avoid showing duplicate snackbar for same message
      if (_lastSnackbarMessage == messageKey) return;
      _lastSnackbarMessage = messageKey;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(messageKey.tr()),
          action: retryActionKey != null
              ? SnackBarAction(
                  label: retryActionKey.tr(),
                  onPressed: () {
                    _handleRetry(retryActionKey);
                  },
                )
              : null,
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
          onVisible: () {
            // Clear the snackbar message from state after showing
            _clearSnackbarMessage();
          },
        ),
      );
    }
  }

  void _handleRetry(String retryAction) {
    final notifier = ref.read(noticeProvider.notifier);
    switch (retryAction) {
      case 'retryMarkRead':
        // The error state should have stored which notice failed
        // For now, we just reload - a more sophisticated implementation
        // would store the noticeId in the error state
        ref.read(noticeProvider.notifier).retry();
        break;
      case 'retryMarkAllRead':
        notifier.retryMarkAllAsRead();
        break;
      default:
        notifier.retry();
    }
  }

  void _clearSnackbarMessage() {
    // We don't clear the state here as it might be needed for UI retry button
    // The state will be cleared when a new operation starts or on success
  }
}