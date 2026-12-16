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
    await api.markAsRead(noticeId);
  }

  @override
  Future<void> markAsUnread(String noticeId) async {
    await api.markAsUnread(noticeId);
  }

  @override
  Future<void> markAllAsRead() async {
    await api.markAllAsRead();
  }
}

void main() {
  group('NoticeNotifier', () {
    late ProviderContainer container;
    late MockNoticeApi mockApi;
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

      final fakeRepo = FakeRepository(mockApi);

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
      final state = container.read(noticeProvider);
      expect(state, isA<NoticeLoading>());
    });

    test('Fetch successful - loads notices', () async {
      container.listen(noticeProvider, (_, __) {}, fireImmediately: true);
      await Future.delayed(const Duration(milliseconds: 50));

      final finalState = container.read(noticeProvider);
      expect(finalState, isA<NoticeData>());

      final dataState = finalState as NoticeData;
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

    test('Error state on failure', () async {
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

    test('Retry after error', () async {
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

      expect(errorContainer.read(noticeProvider), isA<NoticeData>());
      errorContainer.dispose();
    });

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

    test('Filter by category (exams, classes, general)', () async {
      container.listen(noticeProvider, (_, __) {}, fireImmediately: true);
      await Future.delayed(const Duration(milliseconds: 50));

      final notifier = container.read(noticeProvider.notifier);

      await notifier.setFilter(NoticeFilter.exams);
      var dataState = container.read(noticeProvider) as NoticeData;
      expect(dataState.notices.length, 1);
      expect(dataState.notices.single.category, NoticeCategory.exams);

      await notifier.setFilter(NoticeFilter.classes);
      dataState = container.read(noticeProvider) as NoticeData;
      expect(dataState.notices.length, 1);
      expect(dataState.notices.single.category, NoticeCategory.classes);

      await notifier.setFilter(NoticeFilter.general);
      dataState = container.read(noticeProvider) as NoticeData;
      expect(dataState.notices.length, 1);
      expect(dataState.notices.single.category, NoticeCategory.general);
    });

    test('Unread count calculation', () async {
      container.listen(noticeProvider, (_, __) {}, fireImmediately: true);
      await Future.delayed(const Duration(milliseconds: 50));

      final dataState = container.read(noticeProvider) as NoticeData;
      expect(dataState.unreadCount, 2);
    });

    test('Toggle expanded', () async {
      container.listen(noticeProvider, (_, __) {}, fireImmediately: true);
      await Future.delayed(const Duration(milliseconds: 50));

      final notifier = container.read(noticeProvider.notifier);
      notifier.toggleExpanded('n_001');

      var dataState = container.read(noticeProvider) as NoticeData;
      expect(dataState.expandedIds.contains('n_001'), true);

      notifier.toggleExpanded('n_001');
      dataState = container.read(noticeProvider) as NoticeData;
      expect(dataState.expandedIds.contains('n_001'), false);
    });

    test('Only one notice can be expanded at a time', () async {
      container.listen(noticeProvider, (_, __) {}, fireImmediately: true);
      await Future.delayed(const Duration(milliseconds: 50));

      final notifier = container.read(noticeProvider.notifier);
      notifier.toggleExpanded('n_001');
      var dataState = container.read(noticeProvider) as NoticeData;
      expect(dataState.expandedIds, {'n_001'});

      notifier.toggleExpanded('n_002');
      dataState = container.read(noticeProvider) as NoticeData;
      expect(dataState.expandedIds, {'n_002'});
    });

    test('Refresh clears previously expanded notices', () async {
      container.listen(noticeProvider, (_, __) {}, fireImmediately: true);
      await Future.delayed(const Duration(milliseconds: 50));

      final notifier = container.read(noticeProvider.notifier);
      notifier.toggleExpanded('n_001');
      expect(
        (container.read(noticeProvider) as NoticeData).expandedIds,
        {'n_001'},
      );

      await notifier.refresh();
      expect(
        (container.read(noticeProvider) as NoticeData).expandedIds,
        isEmpty,
      );
    });

    test('Mark as read optimistic update', () async {
      container.listen(noticeProvider, (_, __) {}, fireImmediately: true);
      await Future.delayed(const Duration(milliseconds: 50));

      await container.read(noticeProvider.notifier).markAsRead('n_001');

      final dataState = container.read(noticeProvider) as NoticeData;
      expect(dataState.unreadCount, 1);
      expect(dataState.notices.firstWhere((n) => n.id == 'n_001').isRead, true);
    });

    test('Mark all as read optimistic update', () async {
      container.listen(noticeProvider, (_, __) {}, fireImmediately: true);
      await Future.delayed(const Duration(milliseconds: 50));

      await container.read(noticeProvider.notifier).markAllAsRead();

      final dataState = container.read(noticeProvider) as NoticeData;
      expect(dataState.unreadCount, 0);
      expect(dataState.notices.every((n) => n.isRead), true);
    });

    test(
      'Rollback on mark as read failure keeps list and restores unread state',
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
  });
}
