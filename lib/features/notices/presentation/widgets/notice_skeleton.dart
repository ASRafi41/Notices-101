import 'package:flutter/material.dart';
import 'package:notice_101/core/theme/app_spacing.dart';
import 'package:notice_101/core/theme/app_radius.dart';

/// Skeleton loader for a notice card.
/// Used during loading state to show placeholder shapes.
class NoticeSkeleton extends StatelessWidget {
  const NoticeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final baseColor = theme.colorScheme.onSurface.withValues(alpha: 0.12);
    final highlightColor = theme.colorScheme.onSurface.withValues(alpha: 0.08);

    return Card(
      margin: const EdgeInsets.all(AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category chip + time row
            Row(
              children: [
                _SkeletonBox(width: 60, height: 24, baseColor: baseColor, highlightColor: highlightColor, radius: AppRadius.round),
                const Spacer(),
                _SkeletonBox(width: 50, height: 14, baseColor: baseColor, highlightColor: highlightColor, radius: AppRadius.xs),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            // Title line
            _SkeletonBox(width: double.infinity, height: 20, baseColor: baseColor, highlightColor: highlightColor, radius: AppRadius.xs),
            const SizedBox(height: AppSpacing.xs),
            // Second title line (for longer titles)
            _SkeletonBox(width: 120, height: 20, baseColor: baseColor, highlightColor: highlightColor, radius: AppRadius.xs),
            const SizedBox(height: AppSpacing.lg),
            // Body text lines
            _SkeletonBox(width: double.infinity, height: 14, baseColor: baseColor, highlightColor: highlightColor, radius: AppRadius.xs),
            const SizedBox(height: AppSpacing.xs),
            _SkeletonBox(width: double.infinity, height: 14, baseColor: baseColor, highlightColor: highlightColor, radius: AppRadius.xs),
            const SizedBox(height: AppSpacing.xs),
            _SkeletonBox(width: 80, height: 14, baseColor: baseColor, highlightColor: highlightColor, radius: AppRadius.xs),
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

class _SkeletonBoxState extends State<_SkeletonBox> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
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
            color: Color.lerp(widget.baseColor, widget.highlightColor, _animation.value),
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        );
      },
    );
  }
}