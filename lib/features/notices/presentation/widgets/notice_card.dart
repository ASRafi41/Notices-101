import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notice_101/core/theme/app_radius.dart';
import 'package:notice_101/core/theme/app_spacing.dart';
import 'package:notice_101/features/notices/domain/entities/notice.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_notifier.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_state.dart';
import 'localized_text.dart';
import 'notice_attachment_chip.dart';
import 'notice_category_label.dart';

/// Expandable notice card with swipe-to-toggle read/unread and attachment support.
/// Tapping expands in place to show full text and marks unread notices as read.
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

    // Direction matches current state to prevent accidental opposite gestures:
    // swipe right (startToEnd) marks read, swipe left (endToStart) marks unread.
    final swipeDirection = isRead
        ? DismissDirection.endToStart
        : DismissDirection.startToEnd;
    final swipeActionLabel =
        isRead ? context.markAsUnread : context.markAsRead;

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
      margin: const EdgeInsets.all(AppSpacing.sm),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.md),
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
              // Top row: Category chip + Attachment icon + Time
              Row(
                children: [
                  NoticeCategoryLabel(
                    category: notice.category.value,
                    isRead: isRead,
                  ),
                  const Spacer(),
                  if (hasValidAttachment) ...[
                    Icon(
                      Icons.attach_file,
                      size: 16,
                      color: theme.colorScheme.primary.withValues(
                        alpha: isRead ? 0.6 : 1.0,
                      ),
                      semanticLabel: context.attachment,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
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
                context.locale.languageCode == 'bn'
                    ? notice.titleBn
                    : notice.titleEn,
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
                context.locale.languageCode == 'bn'
                    ? notice.bodyBn
                    : notice.bodyEn,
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
                      context.newBadge,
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
                context.locale.languageCode == 'bn'
                    ? notice.titleBn
                    : notice.titleEn,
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
                context.locale.languageCode == 'bn'
                    ? notice.bodyBn
                    : notice.bodyEn,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isRead
                      ? theme.colorScheme.onSurface.withValues(alpha: 0.7)
                      : theme.colorScheme.onSurface,
                  height: 1.5,
                ),
              ),
              if (hasValidAttachment) ...[
                const SizedBox(height: AppSpacing.md),
                NoticeAttachmentChip(url: notice.attachmentUrl),
              ],
              const SizedBox(height: AppSpacing.md),
              // Tap to collapse hint
              Center(
                child: Text(
                  context.tapToCollapse,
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
