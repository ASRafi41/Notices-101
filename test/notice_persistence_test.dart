import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:notice_101/features/notices/data/datasources/mock_notice_api.dart';
import 'package:notice_101/features/notices/data/models/notice_model.dart';
import 'package:notice_101/features/notices/domain/entities/notice.dart';
import 'package:notice_101/features/notices/domain/entities/notice_category.dart';
import 'package:notice_101/features/notices/presentation/providers/manual_providers.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_notifier.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Notice Persistence Tests', () {
    late ProviderContainer container;
    late SharedPreferences prefs;
    late List<Notice> testNotices;

    List<NoticeModel> createFreshModels() => testNotices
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
        .toList();

    ProviderContainer createContainer({MockNoticeApi? api}) {
      return ProviderContainer(
        overrides: [
          mockNoticeApiProvider.overrideWithValue(
            api ??
                MockNoticeApi(
                  normalDelay: const Duration(milliseconds: 10),
                  initialNotices: createFreshModels(),
                ),
          ),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
    }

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

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      container = createContainer();
    });

    Future<void> waitUntilLoaded(ProviderContainer target) async {
      target.listen(noticeProvider, (_, __) {}, fireImmediately: true);
      final deadline = DateTime.now().add(const Duration(seconds: 2));
      while (target.read(noticeProvider) is NoticeLoading &&
          DateTime.now().isBefore(deadline)) {
        await Future.delayed(const Duration(milliseconds: 10));
      }
    }

    tearDown(() {
      container.dispose();
    });

    test(
      'Read one notice and restart - persists and restores read state',
      () async {
        await waitUntilLoaded(container);

        await container.read(noticeProvider.notifier).markAsRead('n_001');

        final flags = prefs.getString('notice_read_flags');
        expect(flags, isNotNull);
        expect(jsonDecode(flags!)['n_001'], true);

        // Simulate restart with fresh in-memory MockNoticeApi
        final restartedContainer = createContainer();
        await waitUntilLoaded(restartedContainer);

        final restoredData =
            restartedContainer.read(noticeProvider) as NoticeData;
        expect(
          restoredData.notices.firstWhere((n) => n.id == 'n_001').isRead,
          true,
        );
        expect(restoredData.unreadCount, 1);

        restartedContainer.dispose();
      },
    );

    test('Read multiple notices and restart - all persist', () async {
      await waitUntilLoaded(container);

      final notifier = container.read(noticeProvider.notifier);
      await notifier.markAsRead('n_001');
      await notifier.markAsRead('n_003');

      final dataState = container.read(noticeProvider) as NoticeData;
      expect(dataState.unreadCount, 0);

      // Simulate restart with fresh MockNoticeApi
      final restartedContainer = createContainer();
      await waitUntilLoaded(restartedContainer);

      final restoredData =
          restartedContainer.read(noticeProvider) as NoticeData;
      expect(restoredData.unreadCount, 0);
      expect(restoredData.notices.every((n) => n.isRead), true);

      restartedContainer.dispose();
    });

    test('Mark all read and restart - all persist as read', () async {
      await waitUntilLoaded(container);

      await container.read(noticeProvider.notifier).markAllAsRead();

      final flags = prefs.getString('notice_read_flags');
      expect(flags, isNotNull);
      final map = jsonDecode(flags!) as Map<String, dynamic>;
      expect(map['n_001'], true);
      expect(map['n_002'], true);
      expect(map['n_003'], true);

      // Simulate restart
      final restartedContainer = createContainer();
      await waitUntilLoaded(restartedContainer);

      final restoredData =
          restartedContainer.read(noticeProvider) as NoticeData;
      expect(restoredData.unreadCount, 0);
      expect(restoredData.notices.every((n) => n.isRead), true);

      restartedContainer.dispose();
    });

    test('Failed save and rollback - no local persistence', () async {
      final failingApi = MockNoticeApi(
        normalDelay: const Duration(milliseconds: 10),
        initialNotices: createFreshModels(),
      )..failNextIndividualSave = true;

      final failingContainer = createContainer(api: failingApi);
      await waitUntilLoaded(failingContainer);

      await failingContainer.read(noticeProvider.notifier).markAsRead('n_001');

      final state = failingContainer.read(noticeProvider) as NoticeData;
      expect(state.notices.firstWhere((n) => n.id == 'n_001').isRead, false);
      expect(state.unreadCount, 2);
      expect(state.snackbarMessage, 'couldNotMarkRead');

      final flags = prefs.getString('notice_read_flags');
      final map = jsonDecode(flags ?? '{}') as Map<String, dynamic>;
      expect(map['n_001'] ?? false, false);

      failingContainer.dispose();
    });

    test('Missing or corrupted local data - handles gracefully', () async {
      await prefs.setString('notice_read_flags', 'not-valid-json{{{');

      final freshContainer = createContainer();
      await waitUntilLoaded(freshContainer);

      final state = freshContainer.read(noticeProvider);
      expect(state, isA<NoticeData>());
      final dataState = state as NoticeData;
      expect(dataState.unreadCount, 2);
      expect(dataState.notices.firstWhere((n) => n.id == 'n_002').isRead, true);

      freshContainer.dispose();
    });

    test(
      'Startup reconciliation - local flags override server unread',
      () async {
        await prefs.setString('notice_read_flags', jsonEncode({'n_001': true}));

        final reconContainer = createContainer();
        await waitUntilLoaded(reconContainer);

        final dataState = reconContainer.read(noticeProvider) as NoticeData;
        expect(
          dataState.notices.firstWhere((n) => n.id == 'n_001').isRead,
          true,
        );
        expect(
          dataState.notices.firstWhere((n) => n.id == 'n_002').isRead,
          true,
        );
        expect(
          dataState.notices.firstWhere((n) => n.id == 'n_003').isRead,
          false,
        );

        reconContainer.dispose();
      },
    );

    test(
      'Mark read notice as unread and restart - persists explicit unread',
      () async {
        await waitUntilLoaded(container);

        // n_002 starts read=true on the mock server; swipe/mark it unread
        await container.read(noticeProvider.notifier).markAsUnread('n_002');

        final flags = prefs.getString('notice_read_flags');
        expect(flags, isNotNull);
        expect(jsonDecode(flags!)['n_002'], false);

        final restartedContainer = createContainer();
        await waitUntilLoaded(restartedContainer);

        final restoredData =
            restartedContainer.read(noticeProvider) as NoticeData;
        expect(
          restoredData.notices.firstWhere((n) => n.id == 'n_002').isRead,
          false,
        );
        expect(restoredData.unreadCount, 3);

        restartedContainer.dispose();
      },
    );
  });
}
