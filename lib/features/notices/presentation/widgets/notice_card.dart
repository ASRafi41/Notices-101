import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:notice_101/core/theme/app_spacing.dart';
import 'package:notice_101/core/theme/app_radius.dart';
import 'package:notice_101/features/notices/domain/entities/notice.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_notifier.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_state.dart';
import 'notice_category_label.dart';

/// Expandable notice card.
/// Tapping expands in place to show full text and marks as read.
class NoticeCard extends ConsumerWidget {
  final Notice notice;

  const NoticeCard({super.key, required this.notice});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(noticeProvider.notifier);
    final isExpanded = ref.watch(noticeProvider.select((s) => s.expandedIds.contains(notice.id)));
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isRead = notice.isRead;

    return AnimatedCrossFade(
      firstChild: _CollapsedCard(
        notice: notice,
        isExpanded: isExpanded,
        onTap: () {
          notifier.toggleExpanded(notice.id);
          if (!isRead) {
            notifier.markAsRead(notice.id);
          }
        },
      ),
      secondChild: _ExpandedCard(
        notice: notice,
        onCollapse: () => notifier.toggleExpanded(notice.id),
      ),
      crossFadeState: isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
      duration: const Duration(milliseconds: 200),
      firstCurve: Curves.easeOut,
      secondCurve: Curves.easeIn,
    );
  }
}

class _CollapsedCard extends StatelessWidget {
  final Notice notice;
  final bool isExpanded;
  final VoidCallback onTap;

  const _CollapsedCard({
    required this.notice,
    required this.isExpanded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isRead = notice.isRead;
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      margin: const EdgeInsets.all(AppSpacing.sm),
      elevation: isRead ? 0 : 1,
      color: isRead
          ? theme.colorScheme.surface.withValues(alpha: 0.5)
          : theme.colorScheme.surface,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: Category chip + Time
              Row(
                children: [
                  NoticeCategoryLabel(
                    category: notice.category.value,
                    isRead: isRead,
                  ),
                  const Spacer(),
                  Text(
                    notice.publishedAt,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: isRead
                          ? theme.colorScheme.onSurface.withValues(alpha: 0.5)
                          : theme.colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              // Title
              Text(
                context.locale.languageCode == 'bn' ? notice.titleBn : notice.titleEn,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: isRead
                      ? theme.colorScheme.onSurface.withValues(alpha: 0.6)
                      : theme.colorScheme.onSurface,
                  fontWeight: isRead ? FontWeight.w400 : FontWeight.w600,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.sm),
              // Body preview
              Text(
                context.locale.languageCode == 'bn' ? notice.bodyBn : notice.bodyEn,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isRead
                      ? theme.colorScheme.onSurface.withValues(alpha: 0.5)
                      : theme.colorScheme.onSurface.withValues(alpha: 0.8),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              // Unread indicator (non-color)
              if (!isRead) ...[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      context.locale.languageCode == 'bn' ? 'নতুন' : 'New',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ExpandedCard extends StatelessWidget {
  final Notice notice;
  final VoidCallback onCollapse;

  const _ExpandedCard({
    required this.notice,
    required this.onCollapse,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isRead = notice.isRead;
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      margin: const EdgeInsets.all(AppSpacing.sm),
      child: InkWell(
        onTap: onCollapse,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: Category chip + Time + Collapse indicator
              Row(
                children: [
                  NoticeCategoryLabel(
                    category: notice.category.value,
                    isRead: isRead,
                  ),
                  const Spacer(),
                  Text(
                    notice.publishedAt,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Icon(
                    Icons.keyboard_arrow_up,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              // Title
              Text(
                context.locale.languageCode == 'bn' ? notice.titleBn : notice.titleEn,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: isRead
                      ? theme.colorScheme.onSurface.withValues(alpha: 0.6)
                      : theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              // Full body text
              Text(
                context.locale.languageCode == 'bn' ? notice.bodyBn : notice.bodyEn,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isRead
                      ? theme.colorScheme.onSurface.withValues(alpha: 0.7)
                      : theme.colorScheme.onSurface,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              // Tap to collapse hint
              Center(
                child: Text(
                  context.locale.languageCode == 'bn' ? 'সংকুচিত করতে ট্যাপ করুন' : 'Tap to collapse',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}