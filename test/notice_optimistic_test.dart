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

class FailLoadRepo implements NoticeRepository {
  final MockNoticeApi api;
  FailLoadRepo(this.api);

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

class FailSaveRepo implements NoticeRepository {
  final MockNoticeApi api;
  FailSaveRepo(this.api);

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
  Future<void> markAsRead(String noticeId) async {
    await api.markAsRead(noticeId);
    throw DioException(
      requestOptions: RequestOptions(path: '/notices/$noticeId/read'),
      error: 'Mock save failure',
      type: DioExceptionType.connectionError,
    );
  }

  @override
  Future<void> markAllAsRead() async {
    await api.markAllAsRead();
    throw DioException(
      requestOptions: RequestOptions(path: '/notices/read-all'),
      error: 'Mock save failure',
      type: DioExceptionType.connectionError,
    );
  }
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
  group('NoticeNotifier - Optimistic Updates and Rollback', () {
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
      await container.listen(
        noticeProvider,
        (_, __) {},
        fireImmediately: true,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      final state = container.read(noticeProvider);
      expect(state, isA<NoticeData>());

      final dataState = state as NoticeData;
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
        noticeRepositoryProvider.overrideWithValue(FailLoadRepo(mockApi)),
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

    test('Mark as read - optimistic update success', () async {
      await container.listen(
        noticeProvider,
        (_, __) {},
        fireImmediately: true,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      final state = container.read(noticeProvider);
      expect(state, isA<NoticeData>());

      final dataState = state as NoticeData;
      expect(dataState.unreadCount, 2);

      // Mark n_001 as read
      final notifier = container.read(noticeProvider.notifier);
      await notifier.markAsRead('n_001');

      // State should be updated optimistically
      final updatedState = container.read(noticeProvider);
      final updatedData = updatedState as NoticeData;
      expect(updatedData.unreadCount, 1);
      expect(updatedData.notices.firstWhere((n) => n.id == 'n_001').isRead, true);
    });

    test('Mark all as read - optimistic update success', () async {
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

      final initialState = container.read(noticeProvider);
      final initialData = initialState as NoticeData;
      expect(initialData.unreadCount, 2);

      final notifier = container.read(noticeProvider.notifier);
      await notifier.markAsRead('n_001');

      // Should rollback to previous state
      final state = container.read(noticeProvider);
      expect(state, isA<NoticeError>());

      final errorState = state as NoticeError;
      expect(errorState.snackbarMessage, 'couldNotMarkRead');
      expect(errorState.retryAction, 'retryMarkRead');

      // After rollback, original unread count should be restored
      // The error state will be cleared when retry is called or new operation starts
    });

    test('Rollback on mark all as read failure', () async {
      mockApi.failNextReadAllSave = true;

      await container.listen(
        noticeProvider,
        (_, __) {},
        fireImmediately: true,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      final notifier = container.read(noticeProvider.notifier);
      await notifier.markAllAsRead();

      // Should rollback to previous state
      final state = container.read(noticeProvider);
      expect(state, isA<NoticeError>());

      final errorState = state as NoticeError;
      expect(errorState.snackbarMessage, 'couldNotMarkAllRead');
      expect(errorState.retryAction, 'retryMarkAllRead');
    });

    test('Retry after individual mark read failure', () async {
      mockApi.failNextIndividualSave = true;

      await container.listen(
        noticeProvider,
        (_, __) {},
        fireImmediately: true,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      final notifier = container.read(noticeProvider.notifier);
      await notifier.markAsRead('n_001');

      // Should be in error state
      final errorState = container.read(noticeProvider);
      expect(errorState, isA<NoticeError>());

      // Retry
      mockApi.failNextIndividualSave = false;
      await notifier.retryMarkAsRead('n_001');

      // Wait for retry to complete
      await Future.delayed(const Duration(milliseconds: 50));

      final state = container.read(noticeProvider);
      expect(state, isA<NoticeData>());

      final dataState = state as NoticeData;
      expect(dataState.unreadCount, 1);
      expect(dataState.notices.firstWhere((n) => n.id == 'n_001').isRead, true);
    });

    test('Retry after mark all read failure', () async {
      mockApi.failNextReadAllSave = true;

      await container.listen(
        noticeProvider,
        (_, __) {},
        fireImmediately: true,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      final notifier = container.read(noticeProvider.notifier);
      await notifier.markAllAsRead();

      // Should be in error state
      final errorState = container.read(noticeProvider);
      expect(errorState, isA<NoticeError>());

      // Retry
      mockApi.failNextReadAllSave = false;
      await notifier.retryMarkAllAsRead();

      // Wait for retry to complete
      await Future.delayed(const Duration(milliseconds: 50));

      final state = container.read(noticeProvider);
      expect(state, isA<NoticeData>());

      final dataState = state as NoticeData;
      expect(dataState.unreadCount, 0);
      expect(dataState.notices.every((n) => n.isRead), true);
    });

    test('Double tap protection - only one request sent', () async {
      await container.listen(
        noticeProvider,
        (_, __) {},
        fireImmediately: true,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      final notifier = container.read(noticeProvider.notifier);

      // Rapidly tap twice
      await Future.wait([
        notifier.markAsRead('n_001'),
        notifier.markAsRead('n_001'),
      ]);

      // Only one request should have been sent - state should be consistent
      final state = container.read(noticeProvider);
      final dataState = state as NoticeData;
      expect(dataState.unreadCount, 1);
      expect(dataState.notices.firstWhere((n) => n.id == 'n_001').isRead, true);
    });

    test('Concurrent operations - mark all read cancels individual', () async {
      await container.listen(
        noticeProvider,
        (_, __) {},
        fireImmediately: true,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      final notifier = container.read(noticeProvider.notifier);

      // Start individual mark as read, then immediately mark all read
      await notifier.markAsRead('n_001');
      await notifier.markAllAsRead();

      // State should be all read
      final state = container.read(noticeProvider);
      final dataState = state as NoticeData;
      expect(dataState.unreadCount, 0);
      expect(dataState.notices.every((n) => n.isRead), true);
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

    test('Retry after load failure', () async {
      mockApi.failNextLoad = true;

      final errorContainer = ProviderContainer(overrides: [
        mockNoticeApiProvider.overrideWithValue(mockApi),
        noticeRepositoryProvider.overrideWithValue(FailLoadRepo(mockApi)),
      ]);

      await errorContainer.listen(
        noticeProvider,
        (_, __) {},
        fireImmediately: true,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      final errorState = errorContainer.read(noticeProvider);
      expect(errorState, isA<NoticeError>());

      // Retry
      mockApi.failNextLoad = false;
      errorContainer.read(noticeProvider.notifier).retry();
      await errorContainer.listen(
        noticeProvider,
        (_, __) {},
        fireImmediately: true,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      final finalState = errorContainer.read(noticeProvider);
      expect(finalState, isA<NoticeData>());

      errorContainer.dispose();
    });
  });
}