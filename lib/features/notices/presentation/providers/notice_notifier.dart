import 'dart:async';
import 'dart:math' as math;

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:notice_101/features/notices/domain/entities/notice_category.dart';
import 'package:notice_101/features/notices/domain/failures/notice_failure.dart';
import 'package:notice_101/features/notices/domain/repositories/notice_repository.dart';
import 'package:notice_101/features/notices/domain/usecases/get_notices.dart';
import 'package:notice_101/features/notices/domain/usecases/mark_all_notices_as_read.dart';
import 'package:notice_101/features/notices/domain/usecases/mark_notice_as_read.dart';
import 'package:notice_101/features/notices/domain/usecases/mark_notice_as_unread.dart';
import 'manual_providers.dart';
import 'notice_state.dart';

part 'notice_notifier.g.dart';

/// Represents a pending operation with its token and metadata.
class _Operation {
  final String id;
  final String type; // 'markAsRead', 'markAsUnread', or 'markAllAsRead'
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

  // Tracks global unread count across category filters so the app bar badge stays accurate.
  int? _globalUnreadCount;

  // Track pending operations with tokens for concurrency control.
  final Map<String, _Operation> _pendingOperations = {};
  final Map<String, Future<void>> _inFlightNoticeWrites = {};
  int _operationVersion = 0;

  @override
  NoticeState build() {
    Future.microtask(() => initialize());
    return const NoticeState.loading();
  }

  NoticeRepository get _repository => ref.read(noticeRepositoryProvider);
  GetNotices get _getNotices => ref.read(getNoticesProvider);
  MarkNoticeAsRead get _markAsRead => ref.read(markNoticeAsReadProvider);
  MarkNoticeAsUnread get _markAsUnread => ref.read(markNoticeAsUnreadProvider);
  MarkAllNoticesAsRead get _markAllRead =>
      ref.read(markAllNoticesAsReadProvider);

  Future<void> _ensureInitialized() {
    return _initFuture ??= _repository.initialize();
  }

  /// Initialize the notifier: initialize repository, then load notices.
  Future<void> initialize() async {
    await _ensureInitialized();
    if (!ref.mounted || _stateEpoch > 0) return;
    await loadNotices();
  }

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
    final loadingUnreadCount = _globalUnreadCount ?? state.unreadCount;

    final loadEpoch = ++_stateEpoch;
    state = NoticeState.loading(
      filter: currentFilter,
      unreadCount: loadingUnreadCount,
    );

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

      if (currentFilter == NoticeFilter.all ||
          currentFilter == NoticeFilter.unread) {
        _globalUnreadCount = notices.where((n) => !n.isRead).length;
      }

      if (notices.isEmpty) {
        state = NoticeState.empty(filter: currentFilter);
        return;
      }

      final visibleUnreadCount = notices.where((n) => !n.isRead).length;
      final effectiveUnreadCount =
          currentFilter == NoticeFilter.all ||
              currentFilter == NoticeFilter.unread
          ? visibleUnreadCount
          : (_globalUnreadCount ?? visibleUnreadCount);

      state = NoticeState.data(
        notices: notices,
        unreadCount: effectiveUnreadCount,
        filter: currentFilter,
        expandedIds: const {},
      );
    } on NoticeFailure catch (e) {
      if (!ref.mounted || loadEpoch != _stateEpoch) return;
      state = NoticeState.error(
        failure: e,
        filter: currentFilter,
        expandedIds: const {},
      );
    } catch (e) {
      if (!ref.mounted || loadEpoch != _stateEpoch) return;
      state = NoticeState.error(
        failure: NoticeFetchFailure(message: e.toString()),
        filter: currentFilter,
        expandedIds: const {},
      );
    }
  }

  /// Refresh current filter.
  Future<void> refresh() async {
    await loadNotices(filter: state.filter);
  }

  /// Change filter and fetch. Ignores redundant taps while already loading the same filter.
  Future<void> setFilter(NoticeFilter filter) async {
    if (state.isLoading && state.filter == filter) return;
    await loadNotices(filter: filter);
  }

  /// Toggle notice expanded state (only one notice expanded at a time).
  void toggleExpanded(String noticeId) {
    final current = state;
    if (current is NoticeData) {
      final isCurrentlyExpanded = current.expandedIds.contains(noticeId);
      final newExpanded = isCurrentlyExpanded ? <String>{} : <String>{noticeId};
      state = current.copyWith(expandedIds: newExpanded);
    } else if (current is NoticeError) {
      final isCurrentlyExpanded = current.expandedIds.contains(noticeId);
      final newExpanded = isCurrentlyExpanded ? <String>{} : <String>{noticeId};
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
            current.failedNoticeId != null ||
            current.undoNoticeId != null ||
            current.undoPreviousIsRead != null)) {
      state = current.copyWith(
        snackbarFailure: null,
        snackbarMessage: null,
        retryAction: null,
        failedNoticeId: null,
        undoNoticeId: null,
        undoPreviousIsRead: null,
      );
    }
  }

  /// Report an attachment link-opening error as a friendly localized snackbar.
  void reportAttachmentOpenError() {
    final current = state;
    if (current is NoticeData) {
      state = current.copyWith(
        snackbarFailure: null,
        snackbarMessage: 'couldNotOpenAttachment',
        retryAction: null,
        failedNoticeId: null,
        undoNoticeId: null,
        undoPreviousIsRead: null,
      );
    }
  }

  int _computeUnreadAfterDelta(
    NoticeData data,
    List<dynamic> updatedNotices,
    int delta,
  ) {
    if (data.filter == NoticeFilter.all || data.filter == NoticeFilter.unread) {
      final count = updatedNotices.where((n) => !n.isRead).length;
      _globalUnreadCount = count;
      return count;
    }
    if (_globalUnreadCount != null) {
      _globalUnreadCount = math.max(0, _globalUnreadCount! + delta);
      return _globalUnreadCount!;
    }
    return updatedNotices.where((n) => !n.isRead).length;
  }

  /// Mark individual notice as read (optimistic update with rollback on failure).
  Future<void> markAsRead(String noticeId) {
    return _applySingleReadMutation(
      noticeId: noticeId,
      targetIsRead: true,
      showUndoSnackbar: false,
    );
  }

  /// Mark individual notice as unread (optimistic update with rollback on failure).
  Future<void> markAsUnread(String noticeId) {
    return _applySingleReadMutation(
      noticeId: noticeId,
      targetIsRead: false,
      showUndoSnackbar: false,
    );
  }

  /// Swipe action: toggles read/unread optimistically and displays an Undo snackbar.
  Future<void> swipeToggleRead(String noticeId) {
    final current = state;
    if (current is! NoticeData) return Future.value();
    final idx = current.notices.indexWhere((n) => n.id == noticeId);
    if (idx == -1) return Future.value();

    return _applySingleReadMutation(
      noticeId: noticeId,
      targetIsRead: !current.notices[idx].isRead,
      showUndoSnackbar: true,
    );
  }

  Future<void> _applySingleReadMutation({
    required String noticeId,
    required bool targetIsRead,
    required bool showUndoSnackbar,
  }) async {
    final current = state;
    if (current is! NoticeData) return;

    final targetIndex = current.notices.indexWhere((n) => n.id == noticeId);
    if (targetIndex == -1 ||
        current.notices[targetIndex].isRead == targetIsRead) {
      return;
    }

    // Prevent duplicate requests for the same notice or conflicts with batch read-all.
    final isConflict = _pendingOperations.values.any(
      (op) => op.id == noticeId || op.type == 'markAllAsRead',
    );
    if (isConflict) return;

    final previousIsRead = current.notices[targetIndex].isRead;
    final opType = targetIsRead ? 'markAsRead' : 'markAsUnread';

    _stateEpoch++;
    final token = _generateToken(opType);
    final operation = _Operation(
      id: noticeId,
      type: opType,
      version: _operationVersion,
    );
    _pendingOperations[token] = operation;

    final updatedNotices = current.notices.map((n) {
      return n.id == noticeId ? n.withRead(targetIsRead) : n;
    }).toList();
    final delta = targetIsRead ? -1 : 1;
    final newUnreadCount = _computeUnreadAfterDelta(
      current,
      updatedNotices,
      delta,
    );

    state = current.copyWith(
      notices: updatedNotices,
      unreadCount: newUnreadCount,
      snackbarFailure: null,
      snackbarMessage: showUndoSnackbar
          ? (targetIsRead ? 'markedAsRead' : 'markedAsUnread')
          : null,
      retryAction: showUndoSnackbar ? 'undo' : null,
      failedNoticeId: null,
      undoNoticeId: showUndoSnackbar ? noticeId : null,
      undoPreviousIsRead: showUndoSnackbar ? previousIsRead : null,
    );

    final writeFuture = targetIsRead
        ? _markAsRead.call(_repository, noticeId)
        : _markAsUnread.call(_repository, noticeId);
    _inFlightNoticeWrites[noticeId] = writeFuture;

    try {
      await writeFuture;
      if (!ref.mounted) return;
      if (_pendingOperations[token]?.version == operation.version) {
        _pendingOperations.remove(token);
      }
    } on NoticeFailure catch (e) {
      _rollbackSingleToggle(token, operation, noticeId, previousIsRead, e);
    } catch (e) {
      _rollbackSingleToggle(
        token,
        operation,
        noticeId,
        previousIsRead,
        targetIsRead
            ? NoticeMarkReadFailure(noticeId: noticeId, message: e.toString())
            : NoticeMarkUnreadFailure(
                noticeId: noticeId,
                message: e.toString(),
              ),
      );
    } finally {
      if (_inFlightNoticeWrites[noticeId] == writeFuture) {
        _inFlightNoticeWrites.remove(noticeId);
      }
    }
  }

  void _rollbackSingleToggle(
    String token,
    _Operation operation,
    String noticeId,
    bool restoreIsRead,
    NoticeFailure failure,
  ) {
    if (!ref.mounted) return;
    if (_pendingOperations[token]?.version != operation.version) return;
    _pendingOperations.remove(token);

    final latest = state;
    if (latest is! NoticeData) return;

    final currentNoticeIdx = latest.notices.indexWhere((n) => n.id == noticeId);
    final currentlyRead = currentNoticeIdx >= 0
        ? latest.notices[currentNoticeIdx].isRead
        : !restoreIsRead;
    final delta = currentlyRead == restoreIsRead ? 0 : (restoreIsRead ? -1 : 1);

    final rolledBackNotices = latest.notices.map((n) {
      return n.id == noticeId ? n.withRead(restoreIsRead) : n;
    }).toList();

    final restoredUnreadCount = _computeUnreadAfterDelta(
      latest,
      rolledBackNotices,
      delta,
    );
    final wasMarkingRead = operation.type == 'markAsRead';

    state = latest.copyWith(
      notices: rolledBackNotices,
      unreadCount: restoredUnreadCount,
      snackbarFailure: failure,
      snackbarMessage: wasMarkingRead
          ? 'couldNotMarkRead'
          : 'couldNotMarkUnread',
      retryAction: wasMarkingRead ? 'retryMarkRead' : 'retryMarkUnread',
      failedNoticeId: noticeId,
      undoNoticeId: null,
      undoPreviousIsRead: null,
    );
  }

  /// Undo a swipe read/unread toggle, syncing both mock API and local storage.
  Future<void> undoReadToggle(String noticeId, bool previousIsRead) async {
    final current = state;
    if (current is! NoticeData) return;

    // Supersede any pending operations for this notice so they cannot stale-rollback.
    _pendingOperations.removeWhere((_, op) => op.id == noticeId);
    _stateEpoch++;

    final opType = previousIsRead ? 'markAsRead' : 'markAsUnread';
    final token = _generateToken(opType);
    final operation = _Operation(
      id: noticeId,
      type: opType,
      version: _operationVersion,
    );
    _pendingOperations[token] = operation;

    final idx = current.notices.indexWhere((n) => n.id == noticeId);
    final currentlyRead = idx >= 0
        ? current.notices[idx].isRead
        : !previousIsRead;
    final delta = currentlyRead == previousIsRead
        ? 0
        : (previousIsRead ? -1 : 1);

    final restoredNotices = current.notices.map((n) {
      return n.id == noticeId ? n.withRead(previousIsRead) : n;
    }).toList();

    state = current.copyWith(
      notices: restoredNotices,
      unreadCount: _computeUnreadAfterDelta(current, restoredNotices, delta),
      snackbarFailure: null,
      snackbarMessage: null,
      retryAction: null,
      failedNoticeId: null,
      undoNoticeId: null,
      undoPreviousIsRead: null,
    );

    // Wait for any prior in-flight write on this notice so API writes stay ordered.
    final priorWrite = _inFlightNoticeWrites[noticeId];
    if (priorWrite != null) {
      try {
        await priorWrite;
      } catch (_) {}
      if (!ref.mounted) return;
      if (_pendingOperations[token]?.version != operation.version) return;
    }

    final undoFuture = previousIsRead
        ? _markAsRead.call(_repository, noticeId)
        : _markAsUnread.call(_repository, noticeId);
    _inFlightNoticeWrites[noticeId] = undoFuture;

    try {
      await undoFuture;
      if (!ref.mounted) return;
      if (_pendingOperations[token]?.version == operation.version) {
        _pendingOperations.remove(token);
      }
    } on NoticeFailure catch (e) {
      _rollbackSingleToggle(token, operation, noticeId, !previousIsRead, e);
    } catch (e) {
      _rollbackSingleToggle(
        token,
        operation,
        noticeId,
        !previousIsRead,
        previousIsRead
            ? NoticeMarkReadFailure(noticeId: noticeId, message: e.toString())
            : NoticeMarkUnreadFailure(
                noticeId: noticeId,
                message: e.toString(),
              ),
      );
    } finally {
      if (_inFlightNoticeWrites[noticeId] == undoFuture) {
        _inFlightNoticeWrites.remove(noticeId);
      }
    }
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

  /// Retry individual mark as unread while preserving list & expansion state.
  Future<void> retryMarkAsUnread(String noticeId) async {
    if (state is NoticeData) {
      await markAsUnread(noticeId);
    } else {
      await loadNotices(filter: state.filter);
      await markAsUnread(noticeId);
    }
  }

  /// Mark all notices as read (optimistic update with rollback on failure).
  Future<void> markAllAsRead() async {
    final current = state;
    if (current is! NoticeData) return;

    final hasBatchOp = _pendingOperations.values.any(
      (op) => op.type == 'markAllAsRead',
    );
    if (hasBatchOp) return;

    // Supersede any pending individual operations so they cannot stale-rollback.
    _pendingOperations.removeWhere(
      (_, op) => op.type == 'markAsRead' || op.type == 'markAsUnread',
    );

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
    final previousGlobalUnread = _globalUnreadCount;
    final previousVisibleUnread = current.unreadCount;

    _globalUnreadCount = 0;
    final updatedNotices = current.notices
        .map((n) => n.withRead(true))
        .toList();
    state = current.copyWith(
      notices: updatedNotices,
      unreadCount: 0,
      snackbarFailure: null,
      snackbarMessage: null,
      retryAction: null,
      failedNoticeId: null,
      undoNoticeId: null,
      undoPreviousIsRead: null,
    );

    try {
      await _markAllRead.call(_repository);
      if (!ref.mounted) return;
      if (_pendingOperations[token]?.version == operation.version) {
        _pendingOperations.remove(token);
      }
    } on NoticeFailure catch (e) {
      _rollbackMarkAllRead(
        token,
        operation,
        previousReadMap,
        previousGlobalUnread,
        previousVisibleUnread,
        e,
      );
    } catch (e) {
      _rollbackMarkAllRead(
        token,
        operation,
        previousReadMap,
        previousGlobalUnread,
        previousVisibleUnread,
        NoticeMarkAllReadFailure(message: e.toString()),
      );
    }
  }

  void _rollbackMarkAllRead(
    String token,
    _Operation operation,
    Map<String, bool> previousReadMap,
    int? previousGlobalUnread,
    int previousVisibleUnread,
    NoticeFailure failure,
  ) {
    if (!ref.mounted) return;
    if (_pendingOperations[token]?.version != operation.version) return;
    _pendingOperations.remove(token);

    final latest = state;
    if (latest is! NoticeData) return;

    _globalUnreadCount = previousGlobalUnread;
    final rolledBackNotices = latest.notices.map((n) {
      final wasRead = previousReadMap[n.id];
      return wasRead != null ? n.withRead(wasRead) : n;
    }).toList();

    final restoredUnread =
        (latest.filter == NoticeFilter.all ||
            latest.filter == NoticeFilter.unread)
        ? rolledBackNotices.where((n) => !n.isRead).length
        : (previousGlobalUnread ?? previousVisibleUnread);

    state = latest.copyWith(
      notices: rolledBackNotices,
      unreadCount: restoredUnread,
      snackbarFailure: failure,
      snackbarMessage: 'couldNotMarkAllRead',
      retryAction: 'retryMarkAllRead',
      failedNoticeId: null,
      undoNoticeId: null,
      undoPreviousIsRead: null,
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
      if (current.retryAction == 'retryMarkUnread' &&
          current.failedNoticeId != null) {
        await markAsUnread(current.failedNoticeId!);
        return;
      }
      if (current.retryAction == 'retryMarkAllRead') {
        await markAllAsRead();
        return;
      }
    }
    await loadNotices(filter: state.filter);
  }

  /// Reset all user data (local read flags, expanded state, pending ops, mock API)
  /// back to a fresh-install state.
  Future<void> resetDemo() async {
    _pendingOperations.clear();
    _inFlightNoticeWrites.clear();
    _globalUnreadCount = null;
    _stateEpoch++;
    state = const NoticeState.loading(filter: NoticeFilter.all, unreadCount: 0);

    await ref.read(noticeLocalDataSourceProvider).clearReadFlags();
    await ref.read(mockNoticeApiProvider).reset();
    await loadNotices(filter: NoticeFilter.all);
  }
}
