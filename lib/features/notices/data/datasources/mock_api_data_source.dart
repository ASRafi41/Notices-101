import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/notice_model.dart';

/// Mock API data source that loads from local JSON and simulates network delay.
///
/// Supports a debug flag to force the next load/save to fail once.
class MockApiDataSource {
  MockApiDataSource({
    this.delay = const Duration(seconds: 5),
    this.shouldFailNextLoad = false,
    this.shouldFailNextSave = false,
  }) {
    _loadMockData();
  }

  /// Artificial delay to show loading state.
  final Duration delay;

  /// Debug flag: fail the next load.
  bool shouldFailNextLoad;

  /// Debug flag: fail the next save.
  bool shouldFailNextSave;

  List<NoticeModel> _notices = [];

  Future<void> _loadMockData() async {
    try {
      final jsonString = await rootBundle.loadString('assets/mock/notices.json');
      final Map<String, dynamic> jsonMap = jsonDecode(jsonString) as Map<String, dynamic>;
      final List<dynamic> noticesJson = jsonMap['notices'] as List<dynamic>;
      _notices = noticesJson
          .map((e) => NoticeModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      _notices = [];
    }
  }

  Future<List<NoticeModel>> getNotices({String? filter}) async {
    await Future.delayed(delay);

    if (shouldFailNextLoad) {
      shouldFailNextLoad = false;
      throw Exception('Mock load failure');
    }

    List<NoticeModel> filtered = _notices;
    if (filter == 'unread') {
      filtered = _notices.where((n) => !n.isRead).toList();
    }

    return filtered;
  }

  Future<NoticeModel> markAsRead(String id) async {
    await Future.delayed(delay);

    if (shouldFailNextSave) {
      shouldFailNextSave = false;
      throw Exception('Mock save failure');
    }

    final index = _notices.indexWhere((n) => n.id == id);
    if (index >= 0) {
      _notices[index] = _notices[index].copyWith(isRead: true);
      return _notices[index];
    }
    throw Exception('Notice not found');
  }

  Future<int> markAllAsRead() async {
    await Future.delayed(delay);

    if (shouldFailNextSave) {
      shouldFailNextSave = false;
      throw Exception('Mock save failure');
    }

    for (var i = 0; i < _notices.length; i++) {
      _notices[i] = _notices[i].copyWith(isRead: true);
    }
    return _notices.length;
  }
}
