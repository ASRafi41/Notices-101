import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  testWidgets('NoticesScreen loads, expands notice, and rolls back with snackbar on failure',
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

    // Card remains visible (rolled back) and snackbar with Retry appears
    expect(find.text('Class rescheduled'), findsWidgets);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}
