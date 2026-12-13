import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:notice_101/features/notices/domain/failures/notice_failure.dart';
import 'package:notice_101/features/notices/domain/repositories/notice_repository.dart';
import 'package:notice_101/features/notices/domain/usecases/get_notices.dart';
import 'package:notice_101/features/notices/domain/usecases/mark_all_notices_as_read.dart';
import 'package:notice_101/features/notices/domain/usecases/mark_notice_as_read.dart';
import 'manual_providers.dart';
import 'notice_state.dart';

part 'notice_notifier.g.dart';

/// Riverpod notifier managing notice list state.
@riverpod
class NoticeNotifier extends _$NoticeNotifier {
  @override
  NoticeState build() {
    // Trigger initial load asynchronously
    Future.microtask(() => loadNotices());
    // Initial state is loading
    return const NoticeState.loading();
  }

  NoticeRepository get _repository => ref.read(noticeRepositoryProvider);
  GetNotices get _getNotices => ref.read(getNoticesProvider);
  MarkNoticeAsRead get _markAsRead => ref.read(markNoticeAsReadProvider);
  MarkAllNoticesAsRead get _markAllRead => ref.read(markAllNoticesAsReadProvider);

  // Track pending operations to prevent duplicate requests
  final Set<String> _pendingMarkRead = {};

  Future<void> loadNotices({NoticeFilter? filter}) async {
    if (!ref.mounted) return;
    state = const NoticeState.loading();

    try {
      final currentFilter = filter ?? state.filter;
      final filterType = currentFilter == NoticeFilter.unread
          ? NoticeFilterType.unread
          : NoticeFilterType.all;
      final notices = await _getNotices.call(
        _repository,
        filterType: filterType,
      );

      if (!ref.mounted) return;

      if (notices.isEmpty) {
        state = NoticeState.empty(filter: currentFilter);
        return;
      }

      final unreadCount = notices.where((n) => !n.isRead).length;
      state = NoticeState.data(
        notices: notices,
        unreadCount: unreadCount,
        filter: currentFilter,
        expandedIds: <String>{},
      );
    } on NoticeFailure catch (e) {
      if (!ref.mounted) return;
      state = NoticeState.error(
        failure: e,
        filter: filter ?? state.filter,
        expandedIds: <String>{},
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = NoticeState.error(
        failure: NoticeFetchFailure(message: e.toString()),
        filter: filter ?? state.filter,
        expandedIds: <String>{},
      );
    }
  }

  /// Refresh current filter
  Future<void> refresh() async {
    await loadNotices(filter: state.filter);
  }

  /// Change filter and fetch
  Future<void> setFilter(NoticeFilter filter) async {
    await loadNotices(filter: filter);
  }

  /// Toggle notice expanded state
  void toggleExpanded(String noticeId) {
    state = state.when(
      data: (notices, unreadCount, filter, expandedIds) {
        final newExpanded = Set<String>.from(expandedIds);
        if (newExpanded.contains(noticeId)) {
          newExpanded.remove(noticeId);
        } else {
          newExpanded.add(noticeId);
        }
        return NoticeState.data(
          notices: notices,
          unreadCount: unreadCount,
          filter: filter,
          expandedIds: newExpanded,
        );
      },
      error: (failure, filter, expandedIds) {
        final newExpanded = Set<String>.from(expandedIds);
        if (newExpanded.contains(noticeId)) {
          newExpanded.remove(noticeId);
        } else {
          newExpanded.add(noticeId);
        }
        return NoticeState.error(
          failure: failure,
          filter: filter,
          expandedIds: newExpanded,
        );
      },
      loading: () => state,
      empty: (filter) => state,
    );
  }

  /// Mark individual notice as read (optimistic update)
  Future<void> markAsRead(String noticeId) async {
    if (_pendingMarkRead.contains(noticeId)) return;
    _pendingMarkRead.add(noticeId);

    final previousState = state;

    // Optimistic update
    state = state.when(
      data: (notices, unreadCount, filter, expandedIds) {
        final updatedNotices = notices.map((n) {
          if (n.id == noticeId && !n.isRead) {
            return n.withRead(true);
          }
          return n;
        }).toList();
        return NoticeState.data(
          notices: updatedNotices,
          unreadCount: unreadCount - 1,
          filter: filter,
          expandedIds: expandedIds,
        );
      },
      loading: () => state,
      empty: (filter) => state,
      error: (failure, filter, expandedIds) => state,
    );

    try {
      await _markAsRead.call(_repository, noticeId);
    } on NoticeFailure catch (e) {
      // Rollback
      state = previousState;
      // Show retry via error state
      state = NoticeState.error(
        failure: e,
        filter: state.filter,
        expandedIds: state.expandedIds,
      );
    } catch (e) {
      state = previousState;
      state = NoticeState.error(
        failure: NoticeMarkReadFailure(noticeId: noticeId, message: e.toString()),
        filter: state.filter,
        expandedIds: state.expandedIds,
      );
    } finally {
      _pendingMarkRead.remove(noticeId);
    }
  }

  /// Mark all notices as read (optimistic update)
  Future<void> markAllAsRead() async {
    final previousState = state;

    // Optimistic update
    state = state.when(
      data: (notices, _, filter, expandedIds) {
        final updatedNotices = notices.map((n) => n.withRead(true)).toList();
        return NoticeState.data(
          notices: updatedNotices,
          unreadCount: 0,
          filter: filter,
          expandedIds: expandedIds,
        );
      },
      loading: () => state,
      empty: (filter) => state,
      error: (failure, filter, expandedIds) => state,
    );

    try {
      await _markAllRead.call(_repository);
    } on NoticeFailure catch (e) {
      state = previousState;
      state = NoticeState.error(
        failure: e,
        filter: state.filter,
        expandedIds: state.expandedIds,
      );
    } catch (e) {
      state = previousState;
      state = NoticeState.error(
        failure: NoticeMarkAllReadFailure(message: e.toString()),
        filter: state.filter,
        expandedIds: state.expandedIds,
      );
    }
  }

  /// Retry failed operation
  Future<void> retry() async {
    await loadNotices(filter: state.filter);
  }
}
