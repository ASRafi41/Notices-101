import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:notice_101/features/notices/domain/entities/notice_category.dart';
import 'package:notice_101/features/notices/domain/failures/notice_failure.dart';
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

  const _Operation({
    required this.id,
    required this.type,
    required this.version,
  });
}

/// Riverpod notifier managing notice list state.
@riverpod
class NoticeNotifier extends _$NoticeNotifier {
  Future<void>? _initFuture;

  // Monotonic epoch incremented on loads and mutations to drop stale responses.
  int _stateEpoch = 0;

  // Track pending operations with tokens for concurrency control.
  final Map<String, _Operation> _pendingOperations = {};
  int _operationVersion = 0;

  @override
  NoticeState build() {
    Future.microtask(() => initialize());
    return const NoticeState.loading();
  }

  NoticeRepository get _repository => ref.read(noticeRepositoryProvider);
  GetNotices get _getNotices => ref.read(getNoticesProvider);
  MarkNoticeAsRead get _markAsRead => ref.read(markNoticeAsReadProvider);
  MarkAllNoticesAsRead get _markAllRead => ref.read(markAllNoticesAsReadProvider);

  Future<void> _ensureInitialized() {
    return _initFuture ??= _repository.initialize();
  }

  /// Initialize the notifier: initialize repository, then load notices.
  Future<void> initialize() async {
    await _ensureInitialized();
    if (!ref.mounted) return;
    await loadNotices();
  }

  /// Generate a unique operation token.
  String _generateToken(String type) {
    _operationVersion++;
    return '${type}_$_operationVersion';
  }

  (NoticeFilterType, NoticeCategory?) _mapFilter(NoticeFilter filter) {
    switch (filter) {
      case NoticeFilter.all:
        return (NoticeFilterType.all, null);
      case NoticeFilter.unread:
        return (NoticeFilterType.unread, null);
      case NoticeFilter.exams:
        return (NoticeFilterType.category, NoticeCategory.exams);
      case NoticeFilter.classes:
        return (NoticeFilterType.category, NoticeCategory.classes);
      case NoticeFilter.general:
        return (NoticeFilterType.category, NoticeCategory.general);
    }
  }

  Future<void> loadNotices({NoticeFilter? filter}) async {
    if (!ref.mounted) return;
    final currentFilter = filter ?? state.filter;
    final preserveExpanded = filter == null || filter == state.filter;
    final previousExpanded =
        preserveExpanded ? Set<String>.from(state.expandedIds) : <String>{};

    final loadEpoch = ++_stateEpoch;
    state = const NoticeState.loading();

    try {
      await _ensureInitialized();
      if (!ref.mounted || loadEpoch != _stateEpoch) return;

      final (filterType, category) = _mapFilter(currentFilter);
      final notices = await _getNotices.call(
        _repository,
        filterType: filterType,
        category: category,
      );

      if (!ref.mounted || loadEpoch != _stateEpoch) return;

      if (notices.isEmpty) {
        state = NoticeState.empty(filter: currentFilter);
        return;
      }

      final visibleIds = notices.map((n) => n.id).toSet();
      final expandedIds = previousExpanded.intersection(visibleIds);
      final unreadCount = notices.where((n) => !n.isRead).length;
      state = NoticeState.data(
        notices: notices,
        unreadCount: unreadCount,
        filter: currentFilter,
        expandedIds: expandedIds,
      );
    } on NoticeFailure catch (e) {
      if (!ref.mounted || loadEpoch != _stateEpoch) return;
      state = NoticeState.error(
        failure: e,
        filter: currentFilter,
        expandedIds: previousExpanded,
      );
    } catch (e) {
      if (!ref.mounted || loadEpoch != _stateEpoch) return;
      state = NoticeState.error(
        failure: NoticeFetchFailure(message: e.toString()),
        filter: currentFilter,
        expandedIds: previousExpanded,
      );
    }
  }

  /// Refresh current filter.
  Future<void> refresh() async {
    await loadNotices(filter: state.filter);
  }

  /// Change filter and fetch.
  Future<void> setFilter(NoticeFilter filter) async {
    await loadNotices(filter: filter);
  }

  /// Toggle notice expanded state.
  void toggleExpanded(String noticeId) {
    final current = state;
    if (current is NoticeData) {
      final newExpanded = Set<String>.from(current.expandedIds);
      if (!newExpanded.add(noticeId)) {
        newExpanded.remove(noticeId);
      }
      state = current.copyWith(expandedIds: newExpanded);
    } else if (current is NoticeError) {
      final newExpanded = Set<String>.from(current.expandedIds);
      if (!newExpanded.add(noticeId)) {
        newExpanded.remove(noticeId);
      }
      state = current.copyWith(expandedIds: newExpanded);
    }
  }

  /// Clear transient snackbar notification fields after presentation.
  void clearSnackbar() {
    final current = state;
    if (current is NoticeData &&
        (current.snackbarMessage != null ||
            current.snackbarFailure != null ||
            current.retryAction != null ||
            current.failedNoticeId != null)) {
      state = current.copyWith(
        snackbarFailure: null,
        snackbarMessage: null,
        retryAction: null,
        failedNoticeId: null,
      );
    }
  }

  /// Mark individual notice as read (optimistic update with rollback on failure).
  Future<void> markAsRead(String noticeId) async {
    final current = state;
    if (current is! NoticeData) return;

    final targetIndex = current.notices.indexWhere((n) => n.id == noticeId);
    if (targetIndex == -1 || current.notices[targetIndex].isRead) return;

    // Prevent duplicate requests for the same notice or conflicts with batch read-all.
    final isDuplicate = _pendingOperations.values.any(
      (op) =>
          (op.type == 'markAsRead' && op.id == noticeId) ||
          op.type == 'markAllAsRead',
    );
    if (isDuplicate) return;

    _stateEpoch++;
    final token = _generateToken('markAsRead');
    final operation = _Operation(
      id: noticeId,
      type: 'markAsRead',
      version: _operationVersion,
    );
    _pendingOperations[token] = operation;

    // Optimistic update: mark read and decrement unread count immediately.
    final updatedNotices = current.notices.map((n) {
      return n.id == noticeId ? n.withRead(true) : n;
    }).toList();
    state = current.copyWith(
      notices: updatedNotices,
      unreadCount: updatedNotices.where((n) => !n.isRead).length,
      snackbarFailure: null,
      snackbarMessage: null,
      retryAction: null,
      failedNoticeId: null,
    );

    try {
      await _markAsRead.call(_repository, noticeId);
      if (!ref.mounted) return;
      if (_pendingOperations[token]?.version == operation.version) {
        _pendingOperations.remove(token);
      }
    } on NoticeFailure catch (e) {
      _rollbackSingleRead(token, operation, noticeId, e);
    } catch (e) {
      _rollbackSingleRead(
        token,
        operation,
        noticeId,
        NoticeMarkReadFailure(noticeId: noticeId, message: e.toString()),
      );
    }
  }

  void _rollbackSingleRead(
    String token,
    _Operation operation,
    String noticeId,
    NoticeFailure failure,
  ) {
    if (!ref.mounted) return;
    if (_pendingOperations[token]?.version != operation.version) return;
    _pendingOperations.remove(token);

    final latest = state;
    if (latest is! NoticeData) return;

    final rolledBackNotices = latest.notices.map((n) {
      return n.id == noticeId ? n.withRead(false) : n;
    }).toList();

    state = latest.copyWith(
      notices: rolledBackNotices,
      unreadCount: rolledBackNotices.where((n) => !n.isRead).length,
      snackbarFailure: failure,
      snackbarMessage: 'couldNotMarkRead',
      retryAction: 'retryMarkRead',
      failedNoticeId: noticeId,
    );
  }

  /// Retry individual mark as read while preserving list & expansion state.
  Future<void> retryMarkAsRead(String noticeId) async {
    if (state is NoticeData) {
      await markAsRead(noticeId);
    } else {
      await loadNotices(filter: state.filter);
      await markAsRead(noticeId);
    }
  }

  /// Mark all notices as read (optimistic update with rollback on failure).
  Future<void> markAllAsRead() async {
    final current = state;
    if (current is! NoticeData) return;

    // Prevent duplicate batch requests.
    final hasBatchOp =
        _pendingOperations.values.any((op) => op.type == 'markAllAsRead');
    if (hasBatchOp) return;

    // Supersede any pending individual operations so they cannot stale-rollback.
    _pendingOperations.removeWhere((_, op) => op.type == 'markAsRead');

    _stateEpoch++;
    final token = _generateToken('markAllAsRead');
    final operation = _Operation(
      id: 'batch',
      type: 'markAllAsRead',
      version: _operationVersion,
    );
    _pendingOperations[token] = operation;

    final previousReadMap = {
      for (final notice in current.notices) notice.id: notice.isRead,
    };

    final updatedNotices = current.notices.map((n) => n.withRead(true)).toList();
    state = current.copyWith(
      notices: updatedNotices,
      unreadCount: 0,
      snackbarFailure: null,
      snackbarMessage: null,
      retryAction: null,
      failedNoticeId: null,
    );

    try {
      await _markAllRead.call(_repository);
      if (!ref.mounted) return;
      if (_pendingOperations[token]?.version == operation.version) {
        _pendingOperations.remove(token);
      }
    } on NoticeFailure catch (e) {
      _rollbackMarkAllRead(token, operation, previousReadMap, e);
    } catch (e) {
      _rollbackMarkAllRead(
        token,
        operation,
        previousReadMap,
        NoticeMarkAllReadFailure(message: e.toString()),
      );
    }
  }

  void _rollbackMarkAllRead(
    String token,
    _Operation operation,
    Map<String, bool> previousReadMap,
    NoticeFailure failure,
  ) {
    if (!ref.mounted) return;
    if (_pendingOperations[token]?.version != operation.version) return;
    _pendingOperations.remove(token);

    final latest = state;
    if (latest is! NoticeData) return;

    final rolledBackNotices = latest.notices.map((n) {
      final wasRead = previousReadMap[n.id];
      return wasRead != null ? n.withRead(wasRead) : n;
    }).toList();

    state = latest.copyWith(
      notices: rolledBackNotices,
      unreadCount: rolledBackNotices.where((n) => !n.isRead).length,
      snackbarFailure: failure,
      snackbarMessage: 'couldNotMarkAllRead',
      retryAction: 'retryMarkAllRead',
      failedNoticeId: null,
    );
  }

  /// Retry mark all as read while preserving list & expansion state.
  Future<void> retryMarkAllAsRead() async {
    if (state is NoticeData) {
      await markAllAsRead();
    } else {
      await loadNotices(filter: state.filter);
      await markAllAsRead();
    }
  }

  /// Retry failed operation.
  Future<void> retry() async {
    final current = state;
    if (current is NoticeData) {
      if (current.retryAction == 'retryMarkRead' &&
          current.failedNoticeId != null) {
        await markAsRead(current.failedNoticeId!);
        return;
      }
      if (current.retryAction == 'retryMarkAllRead') {
        await markAllAsRead();
        return;
      }
    }
    await loadNotices(filter: state.filter);
  }
}
