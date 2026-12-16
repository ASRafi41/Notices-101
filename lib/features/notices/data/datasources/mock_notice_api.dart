import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';

import 'package:notice_101/features/notices/data/models/notice_model.dart';

/// Plain fake API class implementing the Notice endpoints.
///
/// Simpler and more reliable than Dio mock adapter.
/// Supports all requirements: delays, failure switches, filtering, state persistence.
class MockNoticeApi {
  MockNoticeApi({
    this.normalDelay = const Duration(milliseconds: 500),
    this.demoDelay = const Duration(seconds: 5),
    this.useDemoDelay = false,
    this.emptyNextLoad = false,
    this.failNextLoad = false,
    this.failNextIndividualSave = false,
    this.failNextReadAllSave = false,
    List<NoticeModel>? initialNotices,
  }) {
    if (initialNotices != null) {
      _notices = List<NoticeModel>.from(initialNotices);
    } else {
      _initFuture = _loadMockData();
    }
  }

  /// Normal network delay (~500ms).
  final Duration normalDelay;

  /// Demo loading delay (5 seconds for skeleton visibility).
  final Duration demoDelay;

  /// Use 5s demo delay instead of 500ms.
  bool useDemoDelay = false;

  /// One-time demo/failure switches.
  bool emptyNextLoad = false;
  bool failNextLoad = false;
  bool failNextIndividualSave = false;
  bool failNextReadAllSave = false;

  Duration get _currentDelay => useDemoDelay ? demoDelay : normalDelay;

  List<NoticeModel> _notices = [];
  Future<void>? _initFuture;

  /// Ensures async mock JSON asset loading has completed before accessing [_notices].
  Future<void> ensureInitialized() async {
    await _initFuture;
  }

  Future<void> _loadMockData() async {
    try {
      final jsonString = await rootBundle.loadString(
        'assets/mock/notices.json',
      );
      final Map<String, dynamic> jsonMap =
          jsonDecode(jsonString) as Map<String, dynamic>;
      final List<dynamic> noticesJson = jsonMap['notices'] as List<dynamic>;
      _notices = noticesJson
          .map((e) => NoticeModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      _notices = [];
    }
  }

  /// GET /notices?filter={all|unread}
  Future<List<NoticeModel>> getNotices({String? filter}) async {
    await ensureInitialized();
    await Future.delayed(_currentDelay);

    if (failNextLoad) {
      failNextLoad = false;
      throw DioException(
        requestOptions: RequestOptions(path: '/notices'),
        error: 'Mock load failure',
        type: DioExceptionType.connectionError,
      );
    }

    if (emptyNextLoad) {
      emptyNextLoad = false;
      return const [];
    }

    List<NoticeModel> filtered = _notices;
    if (filter == 'unread') {
      filtered = _notices.where((n) => !n.isRead).toList();
    }

    return List<NoticeModel>.unmodifiable(filtered);
  }

  /// POST /notices/{id}/read
  Future<NoticeModel> markAsRead(String id) async {
    await ensureInitialized();
    await Future.delayed(_currentDelay);

    if (failNextIndividualSave) {
      failNextIndividualSave = false;
      throw DioException(
        requestOptions: RequestOptions(path: '/notices/$id/read'),
        error: 'Mock save failure',
        type: DioExceptionType.connectionError,
      );
    }

    final index = _notices.indexWhere((n) => n.id == id);
    if (index >= 0) {
      _notices[index] = _notices[index].copyWith(isRead: true);
      return _notices[index];
    }

    throw DioException(
      requestOptions: RequestOptions(path: '/notices/$id/read'),
      error: 'Notice not found',
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: RequestOptions(path: '/notices/$id/read'),
        statusCode: 404,
      ),
    );
  }

  /// POST /notices/{id}/unread
  Future<NoticeModel> markAsUnread(String id) async {
    await ensureInitialized();
    await Future.delayed(_currentDelay);

    if (failNextIndividualSave) {
      failNextIndividualSave = false;
      throw DioException(
        requestOptions: RequestOptions(path: '/notices/$id/unread'),
        error: 'Mock save failure',
        type: DioExceptionType.connectionError,
      );
    }

    final index = _notices.indexWhere((n) => n.id == id);
    if (index >= 0) {
      _notices[index] = _notices[index].copyWith(isRead: false);
      return _notices[index];
    }

    throw DioException(
      requestOptions: RequestOptions(path: '/notices/$id/unread'),
      error: 'Notice not found',
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: RequestOptions(path: '/notices/$id/unread'),
        statusCode: 404,
      ),
    );
  }

  /// POST /notices/read-all
  Future<int> markAllAsRead() async {
    await ensureInitialized();
    await Future.delayed(_currentDelay);

    if (failNextReadAllSave) {
      failNextReadAllSave = false;
      throw DioException(
        requestOptions: RequestOptions(path: '/notices/read-all'),
        error: 'Mock save failure',
        type: DioExceptionType.connectionError,
      );
    }

    final updatedCount = _notices.where((n) => !n.isRead).length;
    for (var i = 0; i < _notices.length; i++) {
      _notices[i] = _notices[i].copyWith(isRead: true);
    }

    return updatedCount;
  }

  /// Reset to initial state (for testing).
  Future<void> reset() async {
    useDemoDelay = false;
    emptyNextLoad = false;
    failNextLoad = false;
    failNextIndividualSave = false;
    failNextReadAllSave = false;
    _notices.clear();
    _initFuture = _loadMockData();
    await _initFuture;
  }

  /// Get current notices (for testing/inspection).
  List<NoticeModel> get currentNotices => List.unmodifiable(_notices);

  /// For testing: set initial notices directly.
  void setInitialNotices(List<NoticeModel> notices) {
    _notices = List<NoticeModel>.from(notices);
    _initFuture = null;
  }

  /// Load state from local storage (for app startup).
  /// Local read=true flags override server unread state while preserving server read=true.
  void loadState(Map<String, bool> localFlags) {
    syncWithLocal(localFlags);
  }

  /// Sync with local flags (for reconciliation on startup or after fetch).
  /// Explicit local flags (read or unread) take precedence over server state.
  void syncWithLocal(Map<String, bool> localFlags) {
    for (var i = 0; i < _notices.length; i++) {
      final notice = _notices[i];
      if (localFlags.containsKey(notice.id)) {
        final localIsRead = localFlags[notice.id]!;
        if (localIsRead != notice.isRead) {
          _notices[i] = notice.copyWith(isRead: localIsRead);
        }
      }
    }
  }
}
