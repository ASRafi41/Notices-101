import 'package:flutter/material.dart';
import 'package:notice_101/core/theme/app_spacing.dart';
import 'package:notice_101/core/theme/app_radius.dart';
import 'package:notice_101/core/theme/app_colors.dart';
import 'localized_text.dart';

/// Category label chip for notice cards.
/// Uses localized category names.
class NoticeCategoryLabel extends StatelessWidget {
  final String category;
  final bool isRead;

  const NoticeCategoryLabel({
    super.key,
    required this.category,
    this.isRead = false,
  });

  @override
  Widget build(BuildContext context) {
    final label = context.categoryLabel(category);
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: isRead
            ? theme.colorScheme.onSurface.withValues(alpha: 0.08)
            : AppColors.secondary,
        borderRadius: BorderRadius.circular(AppRadius.round),
      ),
      child: Text(
        label,
        style: theme.textTheme.bodySmall?.copyWith(
          color: isRead
              ? theme.colorScheme.onSurface.withValues(alpha: 0.6)
              : AppColors.primary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
