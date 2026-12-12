import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';

import 'package:notice_101/features/notices/data/datasources/mock_notice_api.dart';
import 'package:notice_101/features/notices/data/models/notice_model.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_notifier.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_state.dart';
import 'package:notice_101/features/notices/presentation/providers/manual_providers.dart';
import 'package:notice_101/features/notices/domain/entities/notice.dart';
import 'package:notice_101/features/notices/domain/entities/notice_category.dart';
import 'package:notice_101/features/notices/domain/repositories/notice_repository.dart';
import 'package:notice_101/features/notices/domain/usecases/get_notices.dart';
import 'package:notice_101/features/notices/domain/usecases/mark_all_notices_as_read.dart';
import 'package:notice_101/features/notices/domain/usecases/mark_notice_as_read.dart';
import 'package:notice_101/features/notices/domain/failures/notice_failure.dart';

/// Fake repository that wraps the mock API
class FakeRepository implements NoticeRepository {
  final MockNoticeApi api;
  FakeRepository(this.api);

  @override
  Future<List<Notice>> getNotices({NoticeCategory? filter}) async {
    final filterValue = filter?.value;
    final models = await api.getNotices(filter: filterValue);
    return models.map((m) => Notice(
      id: m.id,
      category: NoticeCategory.fromValue(m.category),
      titleEn: m.titleEn,
      titleBn: m.titleBn,
      bodyEn: m.bodyEn,
      bodyBn: m.bodyBn,
      publishedAt: m.publishedAt,
      isRead: m.isRead,
      attachmentUrl: m.attachmentUrl,
    )).toList();
  }

  @override
  Future<void> markAsRead(String noticeId) async => await api.markAsRead(noticeId);

  @override
  Future<void> markAllAsRead() async => await api.markAllAsRead();
}

class EmptyRepo implements NoticeRepository {
  final MockNoticeApi api;
  EmptyRepo(this.api);

  @override
  Future<List<Notice>> getNotices({NoticeCategory? filter}) async {
    final models = await api.getNotices(filter: filter?.value);
    return models.map((m) => Notice(
      id: m.id,
      category: NoticeCategory.fromValue(m.category),
      titleEn: m.titleEn,
      titleBn: m.titleBn,
      bodyEn: m.bodyEn,
      bodyBn: m.bodyBn,
      publishedAt: m.publishedAt,
      isRead: m.isRead,
      attachmentUrl: m.attachmentUrl,
    )).toList();
  }

  @override
  Future<void> markAsRead(String noticeId) async => await api.markAsRead(noticeId);

  @override
  Future<void> markAllAsRead() async => await api.markAllAsRead();
}

class FailRepo implements NoticeRepository {
  final MockNoticeApi api;
  FailRepo(this.api);

  @override
  Future<List<Notice>> getNotices({NoticeCategory? filter}) async {
    await api.getNotices(filter: filter?.value);
    return [];
  }

  @override
  Future<void> markAsRead(String noticeId) async => await api.markAsRead(noticeId);

  @override
  Future<void> markAllAsRead() async => await api.markAllAsRead();
}

class RetryRepo implements NoticeRepository {
  final MockNoticeApi api;
  RetryRepo(this.api);

  @override
  Future<List<Notice>> getNotices({NoticeCategory? filter}) async {
    final filterValue = filter?.value;
    final models = await api.getNotices(filter: filterValue);
    return models.map((m) => Notice(
      id: m.id,
      category: NoticeCategory.fromValue(m.category),
      titleEn: m.titleEn,
      titleBn: m.titleBn,
      bodyEn: m.bodyEn,
      bodyBn: m.bodyBn,
      publishedAt: m.publishedAt,
      isRead: m.isRead,
      attachmentUrl: m.attachmentUrl,
    )).toList();
  }

  @override
  Future<void> markAsRead(String noticeId) async => await api.markAsRead(noticeId);

  @override
  Future<void> markAllAsRead() async => await api.markAllAsRead();
}

void main() {
  group('NoticeNotifier', () {
    late ProviderContainer container;
    late MockNoticeApi mockApi;
    late List<Notice> testNotices;

    setUpAll(() {
      testNotices = [
        Notice(
          id: 'n_001', category: NoticeCategory.classes,
          titleEn: 'Test 1', titleBn: 'Test 1',
          bodyEn: 'Body 1', bodyBn: 'Body 1',
          publishedAt: '09:45:00', isRead: false,
        ),
        Notice(
          id: 'n_002', category: NoticeCategory.general,
          titleEn: 'Test 2', titleBn: 'Test 2',
          bodyEn: 'Body 2', bodyBn: 'Body 2',
          publishedAt: '11:59:59', isRead: true,
        ),
        Notice(
          id: 'n_003', category: NoticeCategory.exams,
          titleEn: 'Test 3', titleBn: 'Test 3',
          bodyEn: 'Body 3', bodyBn: 'Body 3',
          publishedAt: '16:00:01', isRead: false,
        ),
      ];
    });

    setUp(() {
      mockApi = MockNoticeApi(
        normalDelay: const Duration(milliseconds: 10),
        initialNotices: testNotices.map((n) => NoticeModel(
          id: n.id, category: n.category.value,
          titleEn: n.titleEn, titleBn: n.titleBn,
          bodyEn: n.bodyEn, bodyBn: n.bodyBn,
          publishedAt: n.publishedAt, isRead: n.isRead,
        )).toList(),
      );

      final fakeRepo = FakeRepository(mockApi);

      container = ProviderContainer(overrides: [
        mockNoticeApiProvider.overrideWithValue(mockApi),
        noticeRepositoryProvider.overrideWithValue(fakeRepo),
      ]);
    });

    tearDown(() {
      container.dispose();
    });

    test('Initial state is loading', () {
      final state = container.read(noticeProvider);
      expect(state, isA<NoticeLoading>());
    });

    test('Fetch successful - loads notices', () async {
      // Wait for initial load - listen for state changes
      await container.listen(
        noticeProvider,
        (_, __) {},
        fireImmediately: true,
      );

      // The state should now be loaded since microtask has run
      final state = container.read(noticeProvider);
      if (state is NoticeLoading) {
        // Wait a bit for the microtask to complete
        await Future.delayed(const Duration(milliseconds: 50));
      }

      final finalState = container.read(noticeProvider);
      expect(finalState, isA<NoticeData>());

      final dataState = finalState as NoticeData;
      expect(dataState.notices.length, 3);
      expect(dataState.unreadCount, 2); // n_001 and n_003 are unread
      expect(dataState.filter, NoticeFilter.all);
    });

    test('Empty response shows empty state', () async {
      final emptyApi = MockNoticeApi(
        normalDelay: const Duration(milliseconds: 10),
        initialNotices: [],
      );

      final emptyContainer = ProviderContainer(overrides: [
        mockNoticeApiProvider.overrideWithValue(emptyApi),
        noticeRepositoryProvider.overrideWithValue(EmptyRepo(emptyApi)),
      ]);

      await emptyContainer.listen(
        noticeProvider,
        (_, __) {},
        fireImmediately: true,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      final state = emptyContainer.read(noticeProvider);
      expect(state, isA<NoticeEmpty>());

      emptyContainer.dispose();
    });

    test('Error state on failure', () async {
      mockApi.failNextLoad = true;

      final errorContainer = ProviderContainer(overrides: [
        mockNoticeApiProvider.overrideWithValue(mockApi),
        noticeRepositoryProvider.overrideWithValue(FailRepo(mockApi)),
      ]);

      await errorContainer.listen(
        noticeProvider,
        (_, __) {},
        fireImmediately: true,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      final state = errorContainer.read(noticeProvider);
      expect(state, isA<NoticeError>());

      errorContainer.dispose();
    });

    test('Retry after error', () async {
      mockApi.failNextLoad = true;

      final errorContainer = ProviderContainer(overrides: [
        mockNoticeApiProvider.overrideWithValue(mockApi),
        noticeRepositoryProvider.overrideWithValue(RetryRepo(mockApi)),
      ]);

      await errorContainer.listen(
        noticeProvider,
        (_, __) {},
        fireImmediately: true,
      );
      await Future.delayed(const Duration(milliseconds: 50));
      expect(errorContainer.read(noticeProvider), isA<NoticeError>());

      // Retry
      mockApi.failNextLoad = false;
      errorContainer.read(noticeProvider.notifier).retry();
      await errorContainer.listen(
        noticeProvider,
        (_, __) {},
        fireImmediately: true,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      final state = errorContainer.read(noticeProvider);
      expect(state, isA<NoticeData>());

      errorContainer.dispose();
    });

    test('Filter to unread', () async {
      await container.listen(
        noticeProvider,
        (_, __) {},
        fireImmediately: true,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      final notifier = container.read(noticeProvider.notifier);
      await notifier.setFilter(NoticeFilter.unread);
      await container.listen(
        noticeProvider,
        (_, __) {},
        fireImmediately: true,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      final state = container.read(noticeProvider);
      expect(state.filter, NoticeFilter.unread);
      final dataState = state as NoticeData;
      expect(dataState.notices.every((n) => !n.isRead), true);
    });

    test('Unread count calculation', () async {
      await container.listen(
        noticeProvider,
        (_, __) {},
        fireImmediately: true,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      final state = container.read(noticeProvider);
      final dataState = state as NoticeData;
      expect(dataState.unreadCount, 2);
    });

    test('Toggle expanded', () async {
      await container.listen(
        noticeProvider,
        (_, __) {},
        fireImmediately: true,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      final notifier = container.read(noticeProvider.notifier);
      notifier.toggleExpanded('n_001');

      final state = container.read(noticeProvider);
      final dataState = state as NoticeData;
      expect(dataState.expandedIds.contains('n_001'), true);

      // Toggle again to collapse
      notifier.toggleExpanded('n_001');
      final state2 = container.read(noticeProvider);
      final dataState2 = state2 as NoticeData;
      expect(dataState2.expandedIds.contains('n_001'), false);
    });

    test('Mark as read optimistic update', () async {
      await container.listen(
        noticeProvider,
        (_, __) {},
        fireImmediately: true,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      final notifier = container.read(noticeProvider.notifier);
      await notifier.markAsRead('n_001');

      final state = container.read(noticeProvider);
      final dataState = state as NoticeData;
      expect(dataState.unreadCount, 1);
      expect(dataState.notices.firstWhere((n) => n.id == 'n_001').isRead, true);
    });

    test('Mark all as read optimistic update', () async {
      await container.listen(
        noticeProvider,
        (_, __) {},
        fireImmediately: true,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      final notifier = container.read(noticeProvider.notifier);
      await notifier.markAllAsRead();

      final state = container.read(noticeProvider);
      final dataState = state as NoticeData;
      expect(dataState.unreadCount, 0);
      expect(dataState.notices.every((n) => n.isRead), true);
    });

    test('Rollback on mark as read failure', () async {
      mockApi.failNextIndividualSave = true;

      await container.listen(
        noticeProvider,
        (_, __) {},
        fireImmediately: true,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      final notifier = container.read(noticeProvider.notifier);
      await notifier.markAsRead('n_001');

      // Should rollback to previous state (unread)
      final state = container.read(noticeProvider);
      expect(state, isA<NoticeError>());

      final dataState = state as NoticeError;
      expect(dataState.failure, isA<NoticeMarkReadFailure>());
    });
  });
}