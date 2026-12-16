import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notice_101/core/theme/app_spacing.dart';
import 'package:notice_101/features/notices/domain/entities/notice.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_notifier.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_state.dart';
import 'localized_text.dart';
import 'notice_card.dart';
import 'notice_empty_state.dart';
import 'notice_error_state.dart';
import 'notice_loading_state.dart';
import 'notice_snackbar.dart';

/// Notice list with pull-to-refresh and loading/empty/error states.
class NoticeList extends ConsumerWidget {
  const NoticeList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(noticeProvider);

    return NoticeSnackbar(
      child: state.when(
        loading: (_, __) => const NoticeLoadingState(),
        data: (notices, _, _, _, _, _, _, _, _, _) =>
            _buildDataList(ref, notices),
        empty: (filter) => NoticeEmptyState(
          filter: filter,
          onRefresh: () => ref.read(noticeProvider.notifier).refresh(),
        ),
        error: (_, __, ___, ____, _____) => NoticeErrorState(
          message: context.errorLoad,
          onRetry: () => ref.read(noticeProvider.notifier).retry(),
        ),
      ),
    );
  }

  Widget _buildDataList(WidgetRef ref, List<Notice> notices) {
    final notifier = ref.read(noticeProvider.notifier);

    return RefreshIndicator(
      onRefresh: () => notifier.refresh(),
      child: ListView.builder(
        padding: const EdgeInsets.only(
          top: AppSpacing.sm,
          bottom: AppSpacing.xl,
        ),
        itemCount: notices.length,
        itemBuilder: (_, index) => NoticeCard(notice: notices[index]),
      ),
    );
  }
}
