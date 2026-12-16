import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notice_101/core/theme/app_colors.dart';
import 'package:notice_101/core/theme/app_spacing.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_notifier.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_state.dart';
import 'localized_text.dart';

/// Filter chips for All / Unread / Category.
///
/// Reflects the newly selected filter immediately on tap while the list
/// displays the loading skeleton until notices finish loading.
class NoticeFilterChips extends ConsumerWidget {
  const NoticeFilterChips({super.key});

  String _labelFor(BuildContext context, NoticeFilter filter) {
    switch (filter) {
      case NoticeFilter.all:
        return context.filterAll;
      case NoticeFilter.unread:
        return context.filterUnread;
      case NoticeFilter.exams:
        return context.filterExams;
      case NoticeFilter.classes:
        return context.filterClasses;
      case NoticeFilter.general:
        return context.filterGeneral;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentFilter = ref.watch(noticeProvider.select((s) => s.filter));
    final notifier = ref.read(noticeProvider.notifier);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: [
          for (var i = 0; i < NoticeFilter.values.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            _FilterChip(
              label: _labelFor(context, NoticeFilter.values[i]),
              selected: currentFilter == NoticeFilter.values[i],
              onTap: () => notifier.setFilter(NoticeFilter.values[i]),
            ),
          ],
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

    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: FilterChip(
        label: Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: selected ? Colors.white : theme.colorScheme.onSurface,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
        selected: selected,
        selectedColor: AppColors.primary,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
      ),
    );
  }
}
