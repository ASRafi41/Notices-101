import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notice_101/core/theme/app_spacing.dart';
import 'package:notice_101/features/notices/domain/entities/notice.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_notifier.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_state.dart';

import 'localized_text.dart';
import 'notice_attachment_chip.dart';

/// Expandable notice card matching wireframe layout.
class NoticeCard extends ConsumerWidget {
  final Notice notice;

  const NoticeCard({super.key, required this.notice});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(noticeProvider.notifier);
    final isExpanded = ref.watch(
      noticeProvider.select((s) => s.expandedIds.contains(notice.id)),
    );
    final isRead = notice.isRead;
    final hasValidAttachment =
        parseValidAttachmentUri(notice.attachmentUrl) != null;

    final swipeDirection = isRead
        ? DismissDirection.endToStart
        : DismissDirection.startToEnd;
    final swipeActionLabel = isRead ? context.markAsUnread : context.markAsRead;

    return Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(label: swipeActionLabel): () {
          notifier.swipeToggleRead(notice.id);
        },
      },
      child: Dismissible(
        key: ValueKey('notice_swipe_${notice.id}_$isRead'),
        direction: swipeDirection,
        dismissThresholds: const {
          DismissDirection.startToEnd: 0.4,
          DismissDirection.endToStart: 0.4,
        },
        movementDuration: const Duration(milliseconds: 200),
        background: _SwipeActionBackground(
          alignment: Alignment.centerLeft,
          icon: Icons.mark_email_read_outlined,
          label: context.markAsRead,
          isMarkingRead: true,
        ),
        secondaryBackground: _SwipeActionBackground(
          alignment: Alignment.centerRight,
          icon: Icons.mark_email_unread_outlined,
          label: context.markAsUnread,
          isMarkingRead: false,
        ),
        confirmDismiss: (_) async {
          notifier.swipeToggleRead(notice.id);
          return false;
        },
        child: AnimatedCrossFade(
          firstChild: _CollapsedCard(
            notice: notice,
            hasValidAttachment: hasValidAttachment,
            onTap: () {
              notifier.toggleExpanded(notice.id);
              if (!isRead) {
                notifier.markAsRead(notice.id);
              }
            },
          ),
          secondChild: _ExpandedCard(
            notice: notice,
            hasValidAttachment: hasValidAttachment,
            onCollapse: () => notifier.toggleExpanded(notice.id),
          ),
          crossFadeState: isExpanded
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 200),
          firstCurve: Curves.easeOut,
          secondCurve: Curves.easeIn,
        ),
      ),
    );
  }
}

class _SwipeActionBackground extends StatelessWidget {
  const _SwipeActionBackground({
    required this.alignment,
    required this.icon,
    required this.label,
    required this.isMarkingRead,
  });

  final Alignment alignment;
  final IconData icon;
  final String label;
  final bool isMarkingRead;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final backgroundColor = isMarkingRead
        ? theme.colorScheme.primaryContainer
        : theme.colorScheme.secondaryContainer;
    final foregroundColor = isMarkingRead
        ? theme.colorScheme.onPrimaryContainer
        : theme.colorScheme.onSecondaryContainer;
    final isLeft = alignment == Alignment.centerLeft;

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: alignment,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLeft) ...[
            Icon(icon, color: foregroundColor),
            const SizedBox(width: AppSpacing.sm),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: foregroundColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ] else ...[
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: foregroundColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(icon, color: foregroundColor),
          ],
        ],
      ),
    );
  }
}

class _NoticeCategoryIcon extends StatelessWidget {
  final String category;
  final bool isRead;

  const _NoticeCategoryIcon({required this.category, required this.isRead});

  @override
  Widget build(BuildContext context) {
    IconData iconData;
    switch (category) {
      case 'exams':
        iconData = Icons.campaign_rounded;
        break;
      case 'classes':
        iconData = Icons.videocam_rounded;
        break;
      case 'general':
      default:
        iconData = Icons.notifications_active_rounded;
        break;
    }

    final theme = Theme.of(context);
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: isRead
            ? theme.colorScheme.onSurface.withValues(alpha: 0.06)
            : const Color(0xFFE6F6FA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Icon(
          iconData,
          color: isRead
              ? theme.colorScheme.onSurface.withValues(alpha: 0.35)
              : const Color(0xFF0891B2),
          size: 24,
        ),
      ),
    );
  }
}

class _CollapsedCard extends StatelessWidget {
  final Notice notice;
  final bool hasValidAttachment;
  final VoidCallback onTap;

  const _CollapsedCard({
    required this.notice,
    required this.hasValidAttachment,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isRead = notice.isRead;
    final isBn = context.locale.languageCode == 'bn';
    final title = isBn ? notice.titleBn : notice.titleEn;
    final categoryLabel = context.categoryLabel(notice.category.value);
    final timeStr = formatPublishedAt(context, notice.publishedAt);

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: isRead
            ? theme.colorScheme.surface.withValues(alpha: 0.5)
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isRead
              ? theme.colorScheme.outlineVariant.withValues(alpha: 0.4)
              : const Color(0xFFE2E8F0),
          width: 1.2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _NoticeCategoryIcon(
                  category: notice.category.value,
                  isRead: isRead,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: isRead
                              ? theme.colorScheme.onSurface.withValues(
                                  alpha: 0.55,
                                )
                              : theme.colorScheme.onSurface,
                          fontWeight: isRead
                              ? FontWeight.w500
                              : FontWeight.w700,
                          fontSize: 16,
                          height: 1.25,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$timeStr · $categoryLabel',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isRead
                              ? theme.colorScheme.onSurface.withValues(
                                  alpha: 0.45,
                                )
                              : const Color(0xFF64748B),
                          fontWeight: FontWeight.w400,
                          fontSize: 13,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (!isRead)
                      Text(
                        context.newBadge,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: const Color(0xFF0891B2),
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    if (hasValidAttachment) ...[
                      if (!isRead) const SizedBox(height: 4),
                      Icon(
                        Icons.attach_file,
                        size: 16,
                        color: theme.colorScheme.primary.withValues(
                          alpha: isRead ? 0.6 : 1.0,
                        ),
                        semanticLabel: context.attachment,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExpandedCard extends StatelessWidget {
  final Notice notice;
  final bool hasValidAttachment;
  final VoidCallback onCollapse;

  const _ExpandedCard({
    required this.notice,
    required this.hasValidAttachment,
    required this.onCollapse,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isRead = notice.isRead;
    final isBn = context.locale.languageCode == 'bn';
    final title = isBn ? notice.titleBn : notice.titleEn;
    final body = isBn ? notice.bodyBn : notice.bodyEn;
    final categoryLabel = context.categoryLabel(notice.category.value);
    final timeStr = formatPublishedAt(context, notice.publishedAt);

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: isRead
            ? theme.colorScheme.surface.withValues(alpha: 0.7)
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF0891B2).withValues(alpha: 0.5),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0891B2).withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onCollapse,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _NoticeCategoryIcon(
                      category: notice.category.value,
                      isRead: isRead,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.onSurface,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '$timeStr · $categoryLabel',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: const Color(0xFF64748B),
                              fontWeight: FontWeight.w400,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Icon(
                      Icons.keyboard_arrow_up,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      size: 22,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Divider(
                  height: 1,
                  color: theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.5,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  body,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.9),
                    height: 1.5,
                    fontSize: 14,
                  ),
                ),
                if (hasValidAttachment) ...[
                  const SizedBox(height: AppSpacing.md),
                  NoticeAttachmentChip(url: notice.attachmentUrl),
                ],
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: Text(
                    context.tapToCollapse,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
