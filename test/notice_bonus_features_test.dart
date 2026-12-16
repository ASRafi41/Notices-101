import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:notice_101/features/notices/data/datasources/mock_notice_api.dart';
import 'package:notice_101/features/notices/data/models/notice_model.dart';
import 'package:notice_101/features/notices/presentation/providers/manual_providers.dart';
import 'package:notice_101/features/notices/presentation/screens/notices_screen.dart';
import 'package:notice_101/features/notices/presentation/widgets/notice_attachment_chip.dart';
import 'package:notice_101/features/notices/presentation/widgets/notice_card.dart';
import 'package:notice_101/features/notices/presentation/widgets/notice_loading_state.dart';

class _TestAssetLoader extends AssetLoader {
  const _TestAssetLoader(this.translations);

  final Map<String, Map<String, dynamic>> translations;

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async {
    return translations[locale.languageCode];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<String, Map<String, dynamic>> testTranslations;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    testTranslations = {
      'en':
          jsonDecode(File('assets/translations/en.json').readAsStringSync())
              as Map<String, dynamic>,
      'bn':
          jsonDecode(File('assets/translations/bn.json').readAsStringSync())
              as Map<String, dynamic>,
    };
  });

  List<NoticeModel> createSampleModels() => const [
    NoticeModel(
      id: 'n_001',
      category: 'classes',
      titleEn: 'Class rescheduled',
      titleBn: 'শ্রেণি পরিবর্তিত',
      bodyEn: 'Math class moves to 5 PM.',
      bodyBn: 'গণিত ক্লাস ৫টায়।',
      publishedAt: '09:45:00',
      isRead: false,
    ),
    NoticeModel(
      id: 'n_002',
      category: 'general',
      titleEn: 'Holiday notice',
      titleBn: 'ছুটির নোটিশ',
      bodyEn: 'Off on Monday.',
      bodyBn: 'সোমবার বন্ধ।',
      publishedAt: '11:59:59',
      isRead: true,
      attachmentUrl: 'not-a-valid-url',
    ),
    NoticeModel(
      id: 'n_003',
      category: 'exams',
      titleEn: 'Exam reminder',
      titleBn: 'পরীক্ষার নোটিশ',
      bodyEn: 'Model Test 2 starts at 10 AM.',
      bodyBn: 'মডেল টেস্ট ২ সকাল ১০টায়।',
      publishedAt: '16:00:01',
      isRead: false,
      attachmentUrl: 'https://example.edu/notices/exam-guide.pdf',
    ),
  ];

  Future<void> settleAsync(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 30));
    }
  }

  Future<void> pumpApp(
    WidgetTester tester, {
    required MockNoticeApi mockApi,
    required SharedPreferences prefs,
    AttachmentLinkLauncher? linkLauncher,
  }) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          mockNoticeApiProvider.overrideWithValue(mockApi),
          if (linkLauncher != null)
            attachmentLinkLauncherProvider.overrideWithValue(linkLauncher),
        ],
        child: EasyLocalization(
          supportedLocales: const [Locale('en'), Locale('bn')],
          path: 'assets/translations',
          assetLoader: _TestAssetLoader(testTranslations),
          fallbackLocale: const Locale('en'),
          startLocale: const Locale('en'),
          saveLocale: false,
          child: Builder(
            builder: (context) => MaterialApp(
              locale: context.locale,
              supportedLocales: context.supportedLocales,
              localizationsDelegates: context.localizationDelegates,
              home: const NoticesScreen(),
            ),
          ),
        ),
      ),
    );

    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 25));
      if (find.byType(NoticeCard).evaluate().isNotEmpty) break;
    }
    await tester.pumpAndSettle();
  }

  group('Prompt 11 Bonus Features', () {
    testWidgets(
      'Category filter chips preserve All/Unread filters and global unread count',
      (WidgetTester tester) async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.clear();
        final mockApi = MockNoticeApi(
          normalDelay: const Duration(milliseconds: 10),
          initialNotices: createSampleModels(),
        );

        await pumpApp(tester, mockApi: mockApi, prefs: prefs);

        // Initially 2 unread notices (badge shows 2)
        expect(find.text('2'), findsOneWidget);

        // Switch to General (0 unread in General, but global unread count stays 2)
        await tester.tap(find.widgetWithText(FilterChip, 'General'));
        await settleAsync(tester);
        await tester.pumpAndSettle();

        expect(find.text('Holiday notice'), findsWidgets);
        expect(find.text('Class rescheduled'), findsNothing);
        expect(find.text('2'), findsOneWidget);

        // Switch to Unread filter
        await tester.tap(find.widgetWithText(FilterChip, 'Unread'));
        await settleAsync(tester);
        await tester.pumpAndSettle();

        expect(find.text('Class rescheduled'), findsWidgets);
        expect(find.text('Exam reminder'), findsWidgets);
        expect(find.text('Holiday notice'), findsNothing);

        // Switch back to All filter
        await tester.tap(find.widgetWithText(FilterChip, 'All'));
        await settleAsync(tester);
        await tester.pumpAndSettle();

        expect(find.text('Holiday notice'), findsWidgets);
      },
    );

    testWidgets(
      'Tapping a filter chip immediately marks it selected and shows skeleton until loaded',
      (WidgetTester tester) async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.clear();
        final mockApi = MockNoticeApi(
          normalDelay: const Duration(milliseconds: 20),
          initialNotices: createSampleModels(),
        );

        await pumpApp(tester, mockApi: mockApi, prefs: prefs);

        // Slow down subsequent filter fetch using demoDelay (5s)
        mockApi.useDemoDelay = true;

        // Tap Exams chip and pump only 1 frame (well before 5s finishes)
        await tester.tap(find.widgetWithText(FilterChip, 'Exams'));
        await tester.pump();

        final examsChip = tester.widget<FilterChip>(
          find.widgetWithText(FilterChip, 'Exams'),
        );
        final allChip = tester.widget<FilterChip>(
          find.widgetWithText(FilterChip, 'All'),
        );
        expect(examsChip.selected, isTrue);
        expect(allChip.selected, isFalse);
        expect(find.byType(NoticeLoadingState), findsOneWidget);
        expect(find.text('2'), findsOneWidget);

        // Complete the 5s demo delay
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        expect(find.byType(NoticeLoadingState), findsNothing);
        expect(find.text('Exam reminder'), findsWidgets);
        expect(find.text('Class rescheduled'), findsNothing);
        expect(
          tester
              .widget<FilterChip>(find.widgetWithText(FilterChip, 'Exams'))
              .selected,
          isTrue,
        );
      },
    );

    testWidgets(
      'Swipe unread right to mark read, shows Undo snackbar, and Undo restores unread',
      (WidgetTester tester) async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.clear();
        final mockApi = MockNoticeApi(
          normalDelay: const Duration(milliseconds: 10),
          initialNotices: createSampleModels(),
        );

        await pumpApp(tester, mockApi: mockApi, prefs: prefs);

        expect(find.text('2'), findsOneWidget);

        // Swipe right on unread card n_001
        await tester.drag(find.byType(NoticeCard).first, const Offset(500, 0));
        await tester.pumpAndSettle();

        // Optimistically decremented to 1 unread and Undo snackbar shown
        expect(find.text('1'), findsOneWidget);
        expect(find.text('Notice marked as read'), findsOneWidget);
        expect(find.text('Undo'), findsOneWidget);

        // Tap Undo
        await tester.tap(find.text('Undo'));
        await settleAsync(tester);
        await tester.pumpAndSettle();

        // Restored back to 2 unread in UI and mock API
        expect(find.text('2'), findsOneWidget);
        expect(
          mockApi.currentNotices.firstWhere((n) => n.id == 'n_001').isRead,
          false,
        );
      },
    );

    testWidgets(
      'Swipe read left to mark unread and handles API failure safely with rollback',
      (WidgetTester tester) async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.clear();
        final mockApi = MockNoticeApi(
          normalDelay: const Duration(milliseconds: 20),
          initialNotices: createSampleModels(),
        );

        await pumpApp(tester, mockApi: mockApi, prefs: prefs);

        // Swipe left on read card n_002 (index 1)
        mockApi.failNextIndividualSave = true;
        await tester.drag(find.byType(NoticeCard).at(1), const Offset(-500, 0));
        await settleAsync(tester);
        await tester.pumpAndSettle();

        // Failed API call rolls back unread count to 2 and shows error snackbar with RETRY
        expect(find.text('2'), findsOneWidget);
        expect(find.text("Couldn't mark as unread"), findsOneWidget);
        expect(find.text('RETRY'), findsOneWidget);
      },
    );

    test('parseValidAttachmentUri validates links strictly', () {
      expect(parseValidAttachmentUri(null), isNull);
      expect(parseValidAttachmentUri(''), isNull);
      expect(parseValidAttachmentUri('   '), isNull);
      expect(parseValidAttachmentUri('not-a-valid-url'), isNull);
      expect(parseValidAttachmentUri('javascript:alert(1)'), isNull);
      expect(parseValidAttachmentUri('ftp://files.edu/a.pdf'), isNull);
      expect(
        parseValidAttachmentUri('https://example.edu/notices/exam-guide.pdf'),
        isNotNull,
      );
      expect(parseValidAttachmentUri('http://example.edu/doc'), isNotNull);
    });

    testWidgets(
      'Attachment chip shows only for valid link, opens on tap, and handles launch error gracefully',
      (WidgetTester tester) async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.clear();
        final mockApi = MockNoticeApi(
          normalDelay: const Duration(milliseconds: 10),
          initialNotices: createSampleModels(),
        );

        Uri? launchedUri;
        var shouldLaunchSucceed = true;

        await pumpApp(
          tester,
          mockApi: mockApi,
          prefs: prefs,
          linkLauncher: (uri) async {
            launchedUri = uri;
            return shouldLaunchSucceed;
          },
        );

        // Expand n_002 (has invalid url 'not-a-valid-url') -> no attachment chip inside n_002
        await tester.tap(find.byType(NoticeCard).at(1));
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(NoticeCard).at(1),
            matching: find.byType(NoticeAttachmentChip),
          ),
          findsNothing,
        );

        // Expand n_003 (has valid attachmentUrl) -> attachment chip appears inside n_003
        await tester.tap(find.byType(NoticeCard).at(2));
        await settleAsync(tester);
        await tester.pumpAndSettle();

        final n3Chip = find.descendant(
          of: find.byType(NoticeCard).at(2),
          matching: find.byType(NoticeAttachmentChip),
        );
        expect(n3Chip, findsOneWidget);
        expect(find.text('Attachment: exam-guide.pdf'), findsOneWidget);

        // Tap chip -> opens valid URI
        await tester.tap(n3Chip);
        await tester.pumpAndSettle();
        expect(
          launchedUri.toString(),
          'https://example.edu/notices/exam-guide.pdf',
        );

        // Simulate launch error -> shows friendly localized snackbar
        shouldLaunchSucceed = false;
        await tester.tap(n3Chip);
        await tester.pumpAndSettle();

        expect(find.text("Couldn't open attachment link"), findsOneWidget);
      },
    );
  });
}
