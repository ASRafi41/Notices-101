import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:notice_101/core/theme/theme_controller.dart';
import 'package:notice_101/features/notices/data/datasources/mock_notice_api.dart';
import 'package:notice_101/features/notices/data/models/notice_model.dart';
import 'package:notice_101/features/notices/presentation/providers/manual_providers.dart';
import 'package:notice_101/features/notices/presentation/screens/notices_screen.dart';
import 'package:notice_101/features/notices/presentation/widgets/notice_card.dart';
import 'package:notice_101/features/notices/presentation/widgets/notice_loading_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets(
    'NoticesScreen loads, expands notice, and rolls back with snackbar on failure',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final mockApi = MockNoticeApi(
        normalDelay: const Duration(milliseconds: 10),
        initialNotices: [
          const NoticeModel(
            id: 'n_001',
            category: 'classes',
            titleEn: 'Class rescheduled',
            titleBn: 'শ্রেণি পরিবর্তিত',
            bodyEn: 'Math class moves from 4 PM to 5 PM.',
            bodyBn: 'গণিত ক্লাস ৫টায় হবে।',
            publishedAt: '09:45:00',
            isRead: false,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            mockNoticeApiProvider.overrideWithValue(mockApi),
          ],
          child: EasyLocalization(
            supportedLocales: const [Locale('en'), Locale('bn')],
            path: 'assets/translations',
            fallbackLocale: const Locale('en'),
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

      // Loading state skeleton appears first
      await tester.pump();
      expect(find.byType(NoticeLoadingState), findsOneWidget);

      // Settle initial load
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(find.text('Class rescheduled'), findsWidgets);

      // Simulate save failure when tapping unread notice
      mockApi.failNextIndividualSave = true;
      await tester.tap(find.byType(NoticeCard));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump();

      // Card remains visible (rolled back) and snackbar with RETRY appears
      expect(find.text('Class rescheduled'), findsWidgets);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text("Couldn't mark as read"), findsOneWidget);
      expect(find.text('RETRY'), findsOneWidget);
    },
  );

  testWidgets(
    'DemoControlsSheet Show empty state, Show fetch error, and Fail the next save work',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final mockApi = MockNoticeApi(
        normalDelay: const Duration(milliseconds: 10),
        initialNotices: [
          const NoticeModel(
            id: 'n_001',
            category: 'classes',
            titleEn: 'Class rescheduled',
            titleBn: 'শ্রেণি পরিবর্তিত',
            bodyEn: 'Math class moves from 4 PM to 5 PM.',
            bodyBn: 'গণিত ক্লাস ৫টায় হবে।',
            publishedAt: '09:45:00',
            isRead: false,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            mockNoticeApiProvider.overrideWithValue(mockApi),
          ],
          child: EasyLocalization(
            supportedLocales: const [Locale('en'), Locale('bn')],
            path: 'assets/translations',
            fallbackLocale: const Locale('en'),
            startLocale: const Locale('en'),
            assetLoader: _TestAssetLoader(),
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

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      // 1. Show empty state
      await tester.tap(find.text('Demo Controls'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show empty state'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(find.text('No notices yet'), findsOneWidget);
      expect(
        find.text('New notices from your school\nshow up here'),
        findsOneWidget,
      );

      // 2. Show fetch error -> Retry recovers
      await tester.tap(find.text('Demo Controls'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show fetch error'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(find.text("Couldn't load notices"), findsOneWidget);
      expect(
        find.text('Check your connection and try\nagain.'),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
      expect(find.text('Class rescheduled'), findsWidgets);

      // 3. Fail the next save -> SnackBar shows "Couldn't mark as read" and "RETRY"
      await tester.tap(find.text('Demo Controls'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch).last);
      await tester.pumpAndSettle();
      // Dismiss bottom sheet
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(NoticeCard));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump();

      expect(find.text("Couldn't mark as read"), findsOneWidget);
      expect(find.text('RETRY'), findsOneWidget);
    },
  );

  testWidgets('Changing language updates filter chips and app bar immediately', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final mockApi = MockNoticeApi(
      normalDelay: const Duration(milliseconds: 10),
      initialNotices: [
        const NoticeModel(
          id: 'n_001',
          category: 'classes',
          titleEn: 'Class rescheduled',
          titleBn: 'শ্রেণি পরিবর্তিত',
          bodyEn: 'Math class moves from 4 PM to 5 PM.',
          bodyBn: 'গণিত ক্লাস ৫টায় হবে।',
          publishedAt: '09:45:00',
          isRead: false,
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          mockNoticeApiProvider.overrideWithValue(mockApi),
        ],
        child: EasyLocalization(
          supportedLocales: const [Locale('en'), Locale('bn')],
          path: 'assets/translations',
          fallbackLocale: const Locale('en'),
          startLocale: const Locale('en'),
          assetLoader: _TestAssetLoader(),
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

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.text('All'), findsOneWidget);
    expect(find.text('Unread'), findsOneWidget);

    await tester.tap(find.text('Demo Controls'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('বাংলা'));
    await tester.pumpAndSettle();

    expect(find.text('সব'), findsOneWidget);
    expect(find.text('অপঠিত'), findsOneWidget);
    expect(find.text('নোটিস'), findsOneWidget);
  });

  testWidgets(
    'Reset demo restores fresh-install state (read flags, locale, theme, switches)',
    (WidgetTester tester) async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final mockApi = MockNoticeApi(normalDelay: const Duration(milliseconds: 10));

      late ProviderContainer container;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            mockNoticeApiProvider.overrideWithValue(mockApi),
          ],
          child: EasyLocalization(
            supportedLocales: const [Locale('en'), Locale('bn')],
            path: 'assets/translations',
            fallbackLocale: const Locale('en'),
            startLocale: const Locale('en'),
            assetLoader: _TestAssetLoader(),
            child: Builder(
              builder: (context) {
                container = ProviderScope.containerOf(context);
                return MaterialApp(
                  locale: context.locale,
                  supportedLocales: context.supportedLocales,
                  localizationsDelegates: context.localizationDelegates,
                  home: const NoticesScreen(),
                );
              },
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      // Mutate user data: mark all read, switch language to Bangla, enable dark mode, set failure switch
      await tester.tap(find.text('Mark all read'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
      expect(prefs.getString('notice_read_flags'), isNotNull);

      await tester.tap(find.text('Demo Controls'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('বাংলা'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch).last);
      await tester.pumpAndSettle();

      expect(find.text('সব'), findsOneWidget);
      expect(container.read(themeModeControllerProvider), ThemeMode.light);
      expect(mockApi.failNextIndividualSave, isTrue);

      // Tap Reset demo
      await tester.tap(find.text('Reset demo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      // Verify all user data & switches are reset like a fresh install
      expect(prefs.getString('notice_read_flags'), isNull);
      expect(find.text('All'), findsOneWidget);
      expect(container.read(themeModeControllerProvider), ThemeMode.system);
      expect(mockApi.failNextIndividualSave, isFalse);
      expect(mockApi.failNextReadAllSave, isFalse);
      expect(mockApi.failNextLoad, isFalse);
      expect(mockApi.emptyNextLoad, isFalse);
      expect(mockApi.useDemoDelay, isFalse);
      expect(find.text('Notices'), findsOneWidget);
      expect(find.text('Mark all read'), findsOneWidget);
    },
  );
}

class _TestAssetLoader extends AssetLoader {
  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async {
    final file = File('$path/${locale.languageCode}.json');
    return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  }
}
