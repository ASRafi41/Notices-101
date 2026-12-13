import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:notice_101/features/notices/domain/failures/notice_failure.dart';
import 'package:notice_101/features/notices/domain/entities/notice.dart';
import 'package:notice_101/features/notices/domain/repositories/notice_repository.dart';
import 'package:notice_101/features/notices/domain/usecases/get_notices.dart';
import 'package:notice_101/features/notices/domain/usecases/mark_all_notices_as_read.dart';
import 'package:notice_101/features/notices/domain/usecases/mark_notice_as_read.dart';
import 'manual_providers.dart';
import 'notice_state.dart';

part 'notice_notifier.g.dart';

/// Represents a pending operation with its token and metadata.
class _Operation {
  final String id;
  final String type; // 'markAsRead' or 'markAllAsRead'
  final int version;
  final DateTime timestamp;

  _Operation({
    required this.id,
    required this.type,
    required this.version,
    required this.timestamp,
  });
}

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

  // Track pending operations with tokens for concurrency control
  // Key: operationId, Value: _Operation
  final Map<String, _Operation> _pendingOperations = {};
  int _operationVersion = 0;

  /// Generate a unique operation token
  String _generateToken(String type) {
    _operationVersion++;
    return '${type}_${_operationVersion}_${DateTime.now().millisecondsSinceEpoch}';
  }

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
      error: (failure, filter, expandedIds, _, _) {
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

  /// Mark individual notice as read (optimistic update with rollback on failure)
  Future<void> markAsRead(String noticeId) async {
    // Check if already processing this notice
    final existingOp = _pendingOperations.values.firstWhere(
      (op) => op.type == 'markAsRead' && op.id == noticeId,
      orElse: () => _Operation(id: '', type: '', version: 0, timestamp: DateTime.now()),
    );
    if (existingOp.id.isNotEmpty) return;

    // Check if a batch operation is in progress
    final hasBatchOp = _pendingOperations.values.any((op) => op.type == 'markAllAsRead');
    if (hasBatchOp) return;

    final token = _generateToken('markAsRead');
    final operation = _Operation(
      id: noticeId,
      type: 'markAsRead',
      version: _operationVersion,
      timestamp: DateTime.now(),
    );
    _pendingOperations[token] = operation;

    final previousState = state;

    // Get current notices from any state that has them
    final currentNotices = state.maybeWhen(
      data: (notices, _, _, _) => notices,
      orElse: () => <Notice>[],
    );
    final currentFilter = state.filter;
    final currentExpandedIds = state.expandedIds;

    // Optimistic update - works even from error state (for retries)
    final updatedNotices = currentNotices.map((Notice n) {
      if (n.id == noticeId && !n.isRead) {
        return n.withRead(true);
      }
      return n;
    }).toList();
    final unreadCount = updatedNotices.where((n) => !n.isRead).length;
    state = NoticeState.data(
      notices: updatedNotices,
      unreadCount: unreadCount,
      filter: currentFilter,
      expandedIds: currentExpandedIds,
    );

    try {
      await _markAsRead.call(_repository, noticeId);
      // Success - clear pending operation
      _pendingOperations.remove(token);
    } on NoticeFailure catch (e) {
      // Rollback - only if this operation hasn't been superseded
      if (_pendingOperations[token]?.version == operation.version) {
        _pendingOperations.remove(token);
        state = previousState;
        // Set error state with snackbar message and retry action
        state = NoticeState.error(
          failure: e,
          filter: state.filter,
          expandedIds: state.expandedIds,
          snackbarMessage: 'couldNotMarkRead',
          retryAction: 'retryMarkRead',
        );
      }
    } catch (e) {
      if (_pendingOperations[token]?.version == operation.version) {
        _pendingOperations.remove(token);
        state = previousState;
        state = NoticeState.error(
          failure: NoticeMarkReadFailure(noticeId: noticeId, message: e.toString()),
          filter: state.filter,
          expandedIds: state.expandedIds,
          snackbarMessage: 'couldNotMarkRead',
          retryAction: 'retryMarkRead',
        );
      }
    }
  }

  /// Retry individual mark as read
  Future<void> retryMarkAsRead(String noticeId) async {
    // For retry, we need to load the notices first, then mark as read
    await loadNotices(filter: state.filter);
    await markAsRead(noticeId);
  }

  /// Mark all notices as read (optimistic update with rollback on failure)
  Future<void> markAllAsRead() async {
    // Check if already processing a batch operation
    final existingBatch = _pendingOperations.values.firstWhere(
      (op) => op.type == 'markAllAsRead',
      orElse: () => _Operation(id: '', type: '', version: 0, timestamp: DateTime.now()),
    );
    if (existingBatch.id.isNotEmpty) return;

    // Clear any pending individual operations when batch starts
    _pendingOperations.removeWhere((_, op) => op.type == 'markAsRead');

    final token = _generateToken('markAllAsRead');
    final operation = _Operation(
      id: 'batch',
      type: 'markAllAsRead',
      version: _operationVersion,
      timestamp: DateTime.now(),
    );
    _pendingOperations[token] = operation;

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
      error: (failure, filter, expandedIds, _, _) => state,
    );

    try {
      await _markAllRead.call(_repository);
      // Success - clear pending operation
      _pendingOperations.remove(token);
    } on NoticeFailure catch (e) {
      // Rollback - only if this operation hasn't been superseded
      if (_pendingOperations[token]?.version == operation.version) {
        _pendingOperations.remove(token);
        state = previousState;
        // Set error state with snackbar message and retry action
        state = NoticeState.error(
          failure: e,
          filter: state.filter,
          expandedIds: state.expandedIds,
          snackbarMessage: 'couldNotMarkAllRead',
          retryAction: 'retryMarkAllRead',
        );
      }
    } catch (e) {
      if (_pendingOperations[token]?.version == operation.version) {
        _pendingOperations.remove(token);
        state = previousState;
        state = NoticeState.error(
          failure: NoticeMarkAllReadFailure(message: e.toString()),
          filter: state.filter,
          expandedIds: state.expandedIds,
          snackbarMessage: 'couldNotMarkAllRead',
          retryAction: 'retryMarkAllRead',
        );
      }
    }
  }

  /// Retry mark all as read
  Future<void> retryMarkAllAsRead() async {
    // For retry, we need to load the notices first, then mark all as read
    await loadNotices(filter: state.filter);
    await markAllAsRead();
  }

  /// Retry failed operation (general retry)
  Future<void> retry() async {
    // Check what type of error we have and retry appropriately
    final errorState = state.asError;
    if (errorState != null) {
      if (errorState.retryAction == 'retryMarkRead') {
        // Need to find which notice failed - we'll need to store this info
        // For now, just reload
        await loadNotices(filter: state.filter);
      } else if (errorState.retryAction == 'retryMarkAllRead') {
        await markAllAsRead();
      } else {
        await loadNotices(filter: state.filter);
      }
    } else {
      await loadNotices(filter: state.filter);
    }
  }
}