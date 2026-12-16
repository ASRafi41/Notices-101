import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_state.dart';
import 'package:notice_101/core/theme/app_spacing.dart';
import '../providers/notice_notifier.dart';
import 'localized_text.dart';
import 'unread_count_badge.dart';

/// App bar for the Notices screen.
class NoticesAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const NoticesAppBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(noticeProvider);
    final unreadCount = state.unreadCount;
    final notifier = ref.read(noticeProvider.notifier);

    return AppBar(
      title: Text(context.noticesListTitle),
      centerTitle: false,
      actions: [
        // Unread count badge
        // if (unreadCount > 0)
        //   Padding(
        //     padding: const EdgeInsets.only(right: AppSpacing.md),
        //     child: Center(child: UnreadCountBadge(count: unreadCount)),
        //   ),
        // Mark all read button
        if (unreadCount > 0)
          TextButton(
            onPressed: () => notifier.markAllAsRead(),
            child: const Text("Mark all read", style: TextStyle(fontSize: 18)),
          ),
      ],
    );
  }
}
