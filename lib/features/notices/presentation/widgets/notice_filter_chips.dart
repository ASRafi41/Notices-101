import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notice_101/core/theme/app_spacing.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_notifier.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_state.dart';
import 'localized_text.dart';

/// Filter chips for All / Unread / Category.
class NoticeFilterChips extends ConsumerWidget {
  const NoticeFilterChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentFilter = ref.watch(noticeProvider.select((s) => s.filter));
    final notifier = ref.read(noticeProvider.notifier);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: [
          _FilterChip(
            label: context.filterAll,
            selected: currentFilter == NoticeFilter.all,
            onTap: () => notifier.setFilter(NoticeFilter.all),
          ),
          const SizedBox(width: AppSpacing.sm),
          _FilterChip(
            label: context.filterUnread,
            selected: currentFilter == NoticeFilter.unread,
            onTap: () => notifier.setFilter(NoticeFilter.unread),
          ),
          const SizedBox(width: AppSpacing.sm),
          _FilterChip(
            label: context.filterExams,
            selected: currentFilter == NoticeFilter.exams,
            onTap: () => notifier.setFilter(NoticeFilter.exams),
          ),
          const SizedBox(width: AppSpacing.sm),
          _FilterChip(
            label: context.filterClasses,
            selected: currentFilter == NoticeFilter.classes,
            onTap: () => notifier.setFilter(NoticeFilter.classes),
          ),
          const SizedBox(width: AppSpacing.sm),
          _FilterChip(
            label: context.filterGeneral,
            selected: currentFilter == NoticeFilter.general,
            onTap: () => notifier.setFilter(NoticeFilter.general),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
    );
  }
}