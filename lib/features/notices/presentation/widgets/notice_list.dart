import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notice_101/features/notices/domain/entities/notice.dart';
import 'package:notice_101/features/notices/domain/failures/notice_failure.dart';
import 'package:notice_101/core/theme/app_spacing.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_notifier.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_state.dart';
import 'notice_card.dart';
import 'notice_skeleton.dart';
import 'notice_snackbar.dart';
import 'localized_text.dart';

/// Notice list with pull-to-refresh.
class NoticeList extends ConsumerWidget {
  const NoticeList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(noticeProvider);

    return NoticeSnackbar(
      child: state.when(
      loading: () => _buildLoadingList(context),
      data: (notices, _, _, _) => _buildDataList(context, ref, notices),
      empty: (filter) => _buildEmptyState(context, ref, filter),
      error: (failure, filter, _, _, _) => _buildErrorState(context, ref, failure, filter),
    ),
  );
}

  Widget _buildLoadingList(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      itemCount: 6,
      itemBuilder: (_, __) => const NoticeSkeleton(),
    );
  }

  Widget _buildDataList(BuildContext context, WidgetRef ref, List<Notice> notices) {
    final notifier = ref.read(noticeProvider.notifier);

    return RefreshIndicator(
      onRefresh: () => notifier.refresh(),
      child: ListView.builder(
        padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.xl),
        itemCount: notices.length,
        itemBuilder: (_, index) => NoticeCard(notice: notices[index]),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, WidgetRef ref, NoticeFilter filter) {
    return RefreshIndicator(
      onRefresh: () => ref.read(noticeProvider.notifier).refresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: MediaQuery.of(context).size.height * 0.6,
          ),
          child: filter == NoticeFilter.unread
              ? _EmptyStateUnread()
              : _EmptyStateAll(),
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, WidgetRef ref, NoticeFailure failure, NoticeFilter filter) {
    return RefreshIndicator(
      onRefresh: () => ref.read(noticeProvider.notifier).retry(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: MediaQuery.of(context).size.height * 0.6,
          ),
          child: _ErrorState(
            message: context.errorLoad,
            onRetry: () => ref.read(noticeProvider.notifier).retry(),
          ),
        ),
      ),
    );
  }
}

class _EmptyStateAll extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_none_outlined,
            size: 64,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            context.emptyAll,
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _EmptyStateUnread extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 64,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            context.emptyUnread,
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.primary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.cloud_off_outlined,
            size: 64,
            color: theme.colorScheme.error,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            message,
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.error,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: Text(context.retry),
          ),
        ],
      ),
    );
  }
}