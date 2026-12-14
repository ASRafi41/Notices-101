import 'package:flutter/material.dart';
import 'package:notice_101/core/theme/app_spacing.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_state.dart';
import 'localized_text.dart';

/// Reusable empty state widget supporting All, Unread, and Category filters.
class NoticeEmptyState extends StatelessWidget {
  const NoticeEmptyState({
    super.key,
    required this.filter,
    required this.onRefresh,
  });

  final NoticeFilter filter;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUnreadFilter = filter == NoticeFilter.unread;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isUnreadFilter
                          ? Icons.check_circle_outline
                          : Icons.notifications_none_outlined,
                      size: 64,
                      color: isUnreadFilter
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurface.withValues(alpha: 0.3),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      isUnreadFilter ? context.emptyUnread : context.emptyAll,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: isUnreadFilter
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
