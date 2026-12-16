import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notice_101/core/theme/app_spacing.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_state.dart';

import '../providers/notice_notifier.dart';
import 'localized_text.dart';

/// Clean App bar for the Notices screen displaying title with unread badge and Mark all read button.
class NoticesAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const NoticesAppBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Subscribe to EasyLocalization locale changes so title and actions auto-update.
    context.locale;
    final state = ref.watch(noticeProvider);
    final unreadCount = state.unreadCount;
    final notifier = ref.read(noticeProvider.notifier);

    return AppBar(
      title: Text(context.noticesListTitle),
      centerTitle: false,
      actions: [
        if (unreadCount > 0)
          TextButton.icon(
            onPressed: () => notifier.markAllAsRead(),
            icon: const Icon(
              Icons.done_all,
              color: Color(0xFF0891B2),
              size: 18,
            ),
            label: Text(
              context.markAllRead,
              style: const TextStyle(
                color: Color(0xFF0891B2),
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        const SizedBox(width: AppSpacing.xs),
      ],
    );
  }
}
