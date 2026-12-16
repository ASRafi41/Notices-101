import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:notice_101/features/notices/data/datasources/mock_notice_api.dart';
import 'package:notice_101/features/notices/data/models/notice_model.dart';
import 'package:notice_101/features/notices/domain/entities/notice.dart';
import 'package:notice_101/features/notices/domain/entities/notice_category.dart';
import 'package:notice_101/features/notices/domain/failures/notice_failure.dart';
import 'package:notice_101/features/notices/domain/repositories/notice_repository.dart';
import 'package:notice_101/features/notices/presentation/providers/manual_providers.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_notifier.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_state.dart';

/// Fake repository that wraps the mock API.
class FakeRepository implements NoticeRepository {
  final MockNoticeApi api;
  int markAsReadCalls = 0;
  int markAllAsReadCalls = 0;

  FakeRepository(this.api);

  @override
  Future<void> initialize() async {}

  @override
  Future<List<Notice>> getNotices({NoticeCategory? filter}) async {
    final filterValue = filter?.value;
    final models = await api.getNotices(filter: filterValue);
    return models
        .map(
          (m) => Notice(
            id: m.id,
            category: NoticeCategory.fromValue(m.category),
            titleEn: m.titleEn,
            titleBn: m.titleBn,
            bodyEn: m.bodyEn,
            bodyBn: m.bodyBn,
            publishedAt: m.publishedAt,
            isRead: m.isRead,
            attachmentUrl: m.attachmentUrl,
          ),
        )
        .toList();
  }

  @override
  Future<void> markAsRead(String noticeId) async {
    markAsReadCalls++;
    await api.markAsRead(noticeId);
  }

  @override
  Future<void> markAsUnread(String noticeId) async {
    await api.markAsUnread(noticeId);
  }

  @override
  Future<void> markAllAsRead() async {
    markAllAsReadCalls++;
    await api.markAllAsRead();
  }
}

void main() {
  group('NoticeNotifier - Optimistic Updates and Rollback', () {
    late ProviderContainer container;
    late MockNoticeApi mockApi;
    late FakeRepository fakeRepo;
    late List<Notice> testNotices;

    setUpAll(() {
      testNotices = [
        Notice(
          id: 'n_001',
          category: NoticeCategory.classes,
          titleEn: 'Test 1',
          titleBn: 'Test 1',
          bodyEn: 'Body 1',
          bodyBn: 'Body 1',
          publishedAt: '09:45:00',
          isRead: false,
        ),
        Notice(
          id: 'n_002',
          category: NoticeCategory.general,
          titleEn: 'Test 2',
          titleBn: 'Test 2',
          bodyEn: 'Body 2',
          bodyBn: 'Body 2',
          publishedAt: '11:59:59',
          isRead: true,
        ),
        Notice(
          id: 'n_003',
          category: NoticeCategory.exams,
          titleEn: 'Test 3',
          titleBn: 'Test 3',
          bodyEn: 'Body 3',
          bodyBn: 'Body 3',
          publishedAt: '16:00:01',
          isRead: false,
        ),
      ];
    });

    setUp(() {
      mockApi = MockNoticeApi(
        normalDelay: const Duration(milliseconds: 10),
        initialNotices: testNotices
            .map(
              (n) => NoticeModel(
                id: n.id,
                category: n.category.value,
                titleEn: n.titleEn,
                titleBn: n.titleBn,
                bodyEn: n.bodyEn,
                bodyBn: n.bodyBn,
                publishedAt: n.publishedAt,
                isRead: n.isRead,
              ),
            )
            .toList(),
      );

      fakeRepo = FakeRepository(mockApi);

      container = ProviderContainer(
        overrides: [
          mockNoticeApiProvider.overrideWithValue(mockApi),
          noticeRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('Initial state is loading', () {
      expect(container.read(noticeProvider), isA<NoticeLoading>());
    });

    test('Fetch successful - loads notices', () async {
      container.listen(noticeProvider, (_, __) {}, fireImmediately: true);
      await Future.delayed(const Duration(milliseconds: 50));

      final state = container.read(noticeProvider);
      expect(state, isA<NoticeData>());

      final dataState = state as NoticeData;
      expect(dataState.notices.length, 3);
      expect(dataState.unreadCount, 2);
      expect(dataState.filter, NoticeFilter.all);
    });

    test('Empty response shows empty state', () async {
      final emptyApi = MockNoticeApi(
        normalDelay: const Duration(milliseconds: 10),
        initialNotices: [],
      );

      final emptyContainer = ProviderContainer(
        overrides: [
          mockNoticeApiProvider.overrideWithValue(emptyApi),
          noticeRepositoryProvider.overrideWithValue(FakeRepository(emptyApi)),
        ],
      );

      emptyContainer.listen(noticeProvider, (_, __) {}, fireImmediately: true);
      await Future.delayed(const Duration(milliseconds: 50));

      expect(emptyContainer.read(noticeProvider), isA<NoticeEmpty>());
      emptyContainer.dispose();
    });

    test('Error state on load failure', () async {
      mockApi.failNextLoad = true;

      final errorContainer = ProviderContainer(
        overrides: [
          mockNoticeApiProvider.overrideWithValue(mockApi),
          noticeRepositoryProvider.overrideWithValue(FakeRepository(mockApi)),
        ],
      );

      errorContainer.listen(noticeProvider, (_, __) {}, fireImmediately: true);
      await Future.delayed(const Duration(milliseconds: 50));

      expect(errorContainer.read(noticeProvider), isA<NoticeError>());
      errorContainer.dispose();
    });

    test(
      'Mark as read - optimistic update happens immediately and succeeds',
      () async {
        container.listen(noticeProvider, (_, __) {}, fireImmediately: true);
        await Future.delayed(const Duration(milliseconds: 50));

        final notifier = container.read(noticeProvider.notifier);
        final future = notifier.markAsRead('n_001');

        // Immediately updated before API completes
        final optimisticData = container.read(noticeProvider) as NoticeData;
        expect(optimisticData.unreadCount, 1);
        expect(
          optimisticData.notices.firstWhere((n) => n.id == 'n_001').isRead,
          true,
        );

        await future;

        final finalData = container.read(noticeProvider) as NoticeData;
        expect(finalData.unreadCount, 1);
        expect(finalData.snackbarMessage, isNull);
      },
    );

    test('Mark all as read - optimistic update success', () async {
      container.listen(noticeProvider, (_, __) {}, fireImmediately: true);
      await Future.delayed(const Duration(milliseconds: 50));

      final notifier = container.read(noticeProvider.notifier);
      final future = notifier.markAllAsRead();

      final optimisticData = container.read(noticeProvider) as NoticeData;
      expect(optimisticData.unreadCount, 0);
      expect(optimisticData.notices.every((n) => n.isRead), true);

      await future;

      final finalData = container.read(noticeProvider) as NoticeData;
      expect(finalData.unreadCount, 0);
      expect(finalData.snackbarMessage, isNull);
    });

    test(
      'Rollback on mark as read failure restores unread state, preserves expansion, and sets snackbar',
      () async {
        mockApi.failNextIndividualSave = true;

        container.listen(noticeProvider, (_, __) {}, fireImmediately: true);
        await Future.delayed(const Duration(milliseconds: 50));

        final notifier = container.read(noticeProvider.notifier);
        notifier.toggleExpanded('n_001');
        await notifier.markAsRead('n_001');

        final state = container.read(noticeProvider);
        expect(state, isA<NoticeData>());

        final dataState = state as NoticeData;
        expect(dataState.unreadCount, 2);
        expect(
          dataState.notices.firstWhere((n) => n.id == 'n_001').isRead,
          false,
        );
        expect(dataState.expandedIds.contains('n_001'), true);
        expect(dataState.snackbarFailure, isA<NoticeMarkReadFailure>());
        expect(dataState.snackbarMessage, 'couldNotMarkRead');
        expect(dataState.retryAction, 'retryMarkRead');
        expect(dataState.failedNoticeId, 'n_001');
      },
    );

    test(
      'Rollback on mark all as read failure restores previous read states and sets snackbar',
      () async {
        mockApi.failNextReadAllSave = true;

        container.listen(noticeProvider, (_, __) {}, fireImmediately: true);
        await Future.delayed(const Duration(milliseconds: 50));

        final notifier = container.read(noticeProvider.notifier);
        notifier.toggleExpanded('n_001');
        await notifier.markAllAsRead();

        final state = container.read(noticeProvider);
        expect(state, isA<NoticeData>());

        final dataState = state as NoticeData;
        expect(dataState.unreadCount, 2);
        expect(
          dataState.notices.firstWhere((n) => n.id == 'n_001').isRead,
          false,
        );
        expect(
          dataState.notices.firstWhere((n) => n.id == 'n_002').isRead,
          true,
        );
        expect(
          dataState.notices.firstWhere((n) => n.id == 'n_003').isRead,
          false,
        );
        expect(dataState.expandedIds.contains('n_001'), true);
        expect(dataState.snackbarFailure, isA<NoticeMarkAllReadFailure>());
        expect(dataState.snackbarMessage, 'couldNotMarkAllRead');
        expect(dataState.retryAction, 'retryMarkAllRead');
      },
    );

    test(
      'Retry after individual mark read failure succeeds and preserves expansion',
      () async {
        mockApi.failNextIndividualSave = true;

        container.listen(noticeProvider, (_, __) {}, fireImmediately: true);
        await Future.delayed(const Duration(milliseconds: 50));

        final notifier = container.read(noticeProvider.notifier);
        notifier.toggleExpanded('n_001');
        await notifier.markAsRead('n_001');

        final failedData = container.read(noticeProvider) as NoticeData;
        expect(failedData.snackbarMessage, 'couldNotMarkRead');
        expect(
          failedData.notices.firstWhere((n) => n.id == 'n_001').isRead,
          false,
        );

        mockApi.failNextIndividualSave = false;
        await notifier.retryMarkAsRead('n_001');

        final dataState = container.read(noticeProvider) as NoticeData;
        expect(dataState.unreadCount, 1);
        expect(
          dataState.notices.firstWhere((n) => n.id == 'n_001').isRead,
          true,
        );
        expect(dataState.expandedIds.contains('n_001'), true);
        expect(dataState.snackbarMessage, isNull);
      },
    );

    test('Retry after mark all read failure', () async {
      mockApi.failNextReadAllSave = true;

      container.listen(noticeProvider, (_, __) {}, fireImmediately: true);
      await Future.delayed(const Duration(milliseconds: 50));

      final notifier = container.read(noticeProvider.notifier);
      await notifier.markAllAsRead();

      final failedData = container.read(noticeProvider) as NoticeData;
      expect(failedData.snackbarMessage, 'couldNotMarkAllRead');

      mockApi.failNextReadAllSave = false;
      await notifier.retryMarkAllAsRead();

      final dataState = container.read(noticeProvider) as NoticeData;
      expect(dataState.unreadCount, 0);
      expect(dataState.notices.every((n) => n.isRead), true);
      expect(dataState.snackbarMessage, isNull);
    });

    test('Double tap protection - only one request sent', () async {
      container.listen(noticeProvider, (_, __) {}, fireImmediately: true);
      await Future.delayed(const Duration(milliseconds: 50));

      final notifier = container.read(noticeProvider.notifier);

      await Future.wait([
        notifier.markAsRead('n_001'),
        notifier.markAsRead('n_001'),
      ]);

      final dataState = container.read(noticeProvider) as NoticeData;
      expect(fakeRepo.markAsReadCalls, 1);
      expect(dataState.unreadCount, 1);
      expect(dataState.notices.firstWhere((n) => n.id == 'n_001').isRead, true);
    });

    test(
      'Concurrent operations - failing older individual read does not overwrite newer markAllAsRead',
      () async {
        final slowApi = MockNoticeApi(
          normalDelay: const Duration(milliseconds: 60),
          initialNotices: testNotices
              .map(
                (n) => NoticeModel(
                  id: n.id,
                  category: n.category.value,
                  titleEn: n.titleEn,
                  titleBn: n.titleBn,
                  bodyEn: n.bodyEn,
                  bodyBn: n.bodyBn,
                  publishedAt: n.publishedAt,
                  isRead: n.isRead,
                ),
              )
              .toList(),
        );
        final slowContainer = ProviderContainer(
          overrides: [
            mockNoticeApiProvider.overrideWithValue(slowApi),
            noticeRepositoryProvider.overrideWithValue(FakeRepository(slowApi)),
          ],
        );

        slowContainer.listen(noticeProvider, (_, __) {}, fireImmediately: true);
        await Future.delayed(const Duration(milliseconds: 100));

        final notifier = slowContainer.read(noticeProvider.notifier);

        // Start a failing individual read, then immediately run markAllAsRead.
        slowApi.failNextIndividualSave = true;
        final individualFuture = notifier.markAsRead('n_001');
        final batchFuture = notifier.markAllAsRead();

        await Future.wait([individualFuture, batchFuture]);

        final dataState = slowContainer.read(noticeProvider) as NoticeData;
        expect(dataState.unreadCount, 0);
        expect(dataState.notices.every((n) => n.isRead), true);
        expect(dataState.snackbarMessage, isNull);

        slowContainer.dispose();
      },
    );

    test('Filter to unread', () async {
      container.listen(noticeProvider, (_, __) {}, fireImmediately: true);
      await Future.delayed(const Duration(milliseconds: 50));

      final notifier = container.read(noticeProvider.notifier);
      await notifier.setFilter(NoticeFilter.unread);

      final state = container.read(noticeProvider);
      expect(state.filter, NoticeFilter.unread);
      final dataState = state as NoticeData;
      expect(dataState.notices.every((n) => !n.isRead), true);
    });

    test('Retry after load failure', () async {
      mockApi.failNextLoad = true;

      final errorContainer = ProviderContainer(
        overrides: [
          mockNoticeApiProvider.overrideWithValue(mockApi),
          noticeRepositoryProvider.overrideWithValue(FakeRepository(mockApi)),
        ],
      );

      errorContainer.listen(noticeProvider, (_, __) {}, fireImmediately: true);
      await Future.delayed(const Duration(milliseconds: 50));

      expect(errorContainer.read(noticeProvider), isA<NoticeError>());

      mockApi.failNextLoad = false;
      await errorContainer.read(noticeProvider.notifier).retry();

      final finalState = errorContainer.read(noticeProvider);
      expect(finalState, isA<NoticeData>());

      errorContainer.dispose();
    });
  });
}
