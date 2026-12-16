import 'package:flutter/material.dart';
import 'package:notice_101/core/theme/app_radius.dart';
import 'package:notice_101/core/theme/app_spacing.dart';

/// Skeleton loader for a notice card.
/// Matches the NoticeCard layout exactly (icon box, title, subtitle, badge).
class NoticeSkeleton extends StatelessWidget {
  const NoticeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final baseColor = theme.colorScheme.onSurface.withValues(alpha: 0.10);
    final highlightColor = theme.colorScheme.onSurface.withValues(alpha: 0.04);

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
          width: 1.2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left category icon box placeholder
            _SkeletonBox(
              width: 46,
              height: 46,
              baseColor: baseColor,
              highlightColor: highlightColor,
              radius: 12,
            ),
            const SizedBox(width: AppSpacing.md),
            // Middle column title and subtitle placeholders
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SkeletonBox(
                    width: double.infinity,
                    height: 16,
                    baseColor: baseColor,
                    highlightColor: highlightColor,
                    radius: AppRadius.xs,
                  ),
                  const SizedBox(height: 6),
                  _SkeletonBox(
                    width: 140,
                    height: 14,
                    baseColor: baseColor,
                    highlightColor: highlightColor,
                    radius: AppRadius.xs,
                  ),
                  const SizedBox(height: 8),
                  _SkeletonBox(
                    width: 100,
                    height: 12,
                    baseColor: baseColor,
                    highlightColor: highlightColor,
                    radius: AppRadius.xs,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            // Right "New" badge placeholder
            _SkeletonBox(
              width: 32,
              height: 14,
              baseColor: baseColor,
              highlightColor: highlightColor,
              radius: AppRadius.xs,
            ),
          ],
        ),
      ),
    );
  }
}

class _SkeletonBox extends StatefulWidget {
  final double width;
  final double height;
  final Color baseColor;
  final Color highlightColor;
  final double radius;

  const _SkeletonBox({
    required this.width,
    required this.height,
    required this.baseColor,
    required this.highlightColor,
    required this.radius,
  });

  @override
  State<_SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<_SkeletonBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    _animation = Tween<double>(
      begin: 0.6,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: Color.lerp(
              widget.baseColor,
              widget.highlightColor,
              _animation.value,
            ),
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        );
      },
    );
  }
}
