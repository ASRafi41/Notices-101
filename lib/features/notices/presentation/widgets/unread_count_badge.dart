import 'package:flutter/material.dart';
import 'package:notice_101/core/theme/app_spacing.dart';
import 'package:notice_101/core/theme/app_radius.dart';
import 'package:notice_101/core/theme/app_colors.dart';

/// Badge showing the unread notice count.
/// Visible in both light and dark themes with accessible contrast.
class UnreadCountBadge extends StatelessWidget {
  final int count;

  const UnreadCountBadge({super.key, required this.count});

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.unreadIndicatorDark
            : AppColors.unreadIndicatorLight,
        borderRadius: BorderRadius.circular(AppRadius.round),
      ),
      child: Text(
        count > 99 ? '99+' : count.toString(),
        style: theme.textTheme.bodySmall?.copyWith(
          color: isDark ? AppColors.darkSurface : Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 11,
        ),
      ),
    );
  }
}
