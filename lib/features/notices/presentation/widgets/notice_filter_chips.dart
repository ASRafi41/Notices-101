import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notice_101/core/theme/app_colors.dart';
import 'package:notice_101/core/theme/app_spacing.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_notifier.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_state.dart';
import 'localized_text.dart';

/// Filter chips for All / Unread / Category with badges.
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
    // Subscribe to EasyLocalization locale changes so chip labels auto-update.
    context.locale;
    final currentFilter = ref.watch(noticeProvider.select((s) => s.filter));
    final unreadCount = ref.watch(noticeProvider.select((s) => s.unreadCount));
    final notifier = ref.read(noticeProvider.notifier);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: [
          for (var i = 0; i < NoticeFilter.values.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            _FilterChip(
              filter: NoticeFilter.values[i],
              label: _labelFor(context, NoticeFilter.values[i]),
              selected: currentFilter == NoticeFilter.values[i],
              unreadCount: NoticeFilter.values[i] == NoticeFilter.unread
                  ? unreadCount
                  : 0,
              onTap: () => notifier.setFilter(NoticeFilter.values[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final NoticeFilter filter;
  final String label;
  final bool selected;
  final int unreadCount;
  final VoidCallback onTap;

  const _FilterChip({
    required this.filter,
    required this.label,
    required this.selected,
    required this.unreadCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final selectedBg = AppColors.primary;
    final unselectedBg = isDark ? const Color(0xFF1E3E4D) : AppColors.secondary;
    final selectedTextColor = Colors.white;
    final unselectedTextColor = isDark
        ? const Color(0xFFE6F6FA)
        : theme.colorScheme.onSurface;

    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: FilterChip(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: selected ? selectedTextColor : unselectedTextColor,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            if (unreadCount > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFE5484D),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$unreadCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
        selected: selected,
        selectedColor: selectedBg,
        backgroundColor: unselectedBg,
        side: BorderSide(
          color: selected
              ? AppColors.primary
              : (isDark ? const Color(0xFF2C566B) : Colors.transparent),
          width: 1,
        ),
        onSelected: (_) => onTap(),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
      ),
    );
  }
}
