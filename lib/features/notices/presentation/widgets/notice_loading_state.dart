import 'package:flutter/material.dart';
import 'package:notice_101/core/theme/app_spacing.dart';
import 'notice_skeleton.dart';

/// Reusable loading skeleton list state for the notice board.
class NoticeLoadingState extends StatelessWidget {
  const NoticeLoadingState({super.key, this.itemCount = 6});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      itemCount: itemCount,
      itemBuilder: (_, __) => const NoticeSkeleton(),
    );
  }
}
