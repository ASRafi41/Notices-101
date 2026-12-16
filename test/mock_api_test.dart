import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:notice_101/features/notices/data/datasources/mock_notice_api.dart';
import 'package:notice_101/features/notices/data/models/notice_model.dart';

void main() {
  group('MockNoticeApi', () {
    late List<NoticeModel> testNotices;
    late MockNoticeApi api;

    setUpAll(() async {
      // Load test data from JSON
      // Note: In test environment, we need to read the asset differently
      // For now, create minimal test data
      testNotices = [
        NoticeModel(
          id: 'n_001',
          category: 'classes',
          titleEn: 'Test 1',
          titleBn: 'Test 1',
          bodyEn: 'Body 1',
          bodyBn: 'Body 1',
          publishedAt: '09:45:00',
          isRead: false,
        ),
        NoticeModel(
          id: 'n_002',
          category: 'general',
          titleEn: 'Test 2',
          titleBn: 'Test 2',
          bodyEn: 'Body 2',
          bodyBn: 'Body 2',
          publishedAt: '11:59:59',
          isRead: true,
        ),
        NoticeModel(
          id: 'n_003',
          category: 'exams',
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
      api = MockNoticeApi(
        normalDelay: const Duration(milliseconds: 10),
        initialNotices: List.from(testNotices),
      );
    });

    test('GET /notices returns all notices', () async {
      final notices = await api.getNotices();
      expect(notices.length, 3);
    });

    test('GET /notices?filter=unread returns only unread', () async {
      final unread = await api.getNotices(filter: 'unread');
      expect(unread.length, 2); // n_001 and n_003 are unread
      expect(unread.every((n) => !n.isRead), true);
    });

    test('POST /notices/{id}/read marks notice as read', () async {
      final result = await api.markAsRead('n_001');
      expect(result.id, 'n_001');
      expect(result.isRead, true);

      // Verify persisted in subsequent GET
      final all = await api.getNotices();
      expect(all.firstWhere((n) => n.id == 'n_001').isRead, true);
    });

    test('POST /notices/read-all marks all as read', () async {
      final count = await api.markAllAsRead();
      expect(count, 2); // 2 were unread

      // Verify all are read
      final all = await api.getNotices();
      expect(all.every((n) => n.isRead), true);
    });

    test('Failure switch: failNextLoad', () async {
      api.failNextLoad = true;
      await expectLater(api.getNotices(), throwsA(isA<DioException>()));
    });

    test('Failure switch: failNextIndividualSave', () async {
      api.failNextIndividualSave = true;
      await expectLater(api.markAsRead('n_001'), throwsA(isA<DioException>()));
    });

    test('Failure switch: failNextReadAllSave', () async {
      api.failNextReadAllSave = true;
      await expectLater(api.markAllAsRead(), throwsA(isA<DioException>()));
    });

    test('Unknown ID returns 404 DioException', () async {
      await expectLater(
        api.markAsRead('nonexistent'),
        throwsA(
          predicate((e) => e is DioException && e.response?.statusCode == 404),
        ),
      );
    });
  });
}
