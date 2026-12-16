import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:notice_101/core/theme/app_colors.dart';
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
    // Subscribe to EasyLocalization locale changes so empty state text auto-updates.
    context.locale;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isUnreadFilter = filter == NoticeFilter.unread;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 88,
                        height: 88,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDark
                              ? AppColors.primary.withValues(alpha: 0.16)
                              : AppColors.secondary,
                        ),
                        alignment: Alignment.center,
                        child: isUnreadFilter
                            ? const Icon(
                                Icons.check_circle_outline,
                                size: 42,
                                color: AppColors.primary,
                              )
                            : const Text('📢', style: TextStyle(fontSize: 38)),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        isUnreadFilter
                            ? context.emptyUnread
                            : context.emptyAll,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        isUnreadFilter
                            ? context.emptyUnreadSubtitle
                            : context.emptyAllSubtitle,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.6,
                          ),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
