import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:notice_101/features/notices/data/datasources/mock_notice_api.dart';
import 'package:notice_101/features/notices/data/datasources/notice_local_data_source.dart';
import 'package:notice_101/features/notices/data/datasources/notice_remote_data_source.dart';
import 'package:notice_101/features/notices/data/repositories/notice_repository_impl.dart';
import 'package:notice_101/features/notices/domain/repositories/notice_repository.dart';
import 'package:notice_101/features/notices/domain/usecases/get_notices.dart';
import 'package:notice_101/features/notices/domain/usecases/mark_all_notices_as_read.dart';
import 'package:notice_101/features/notices/domain/usecases/mark_notice_as_read.dart';
import 'package:notice_101/features/notices/domain/usecases/mark_notice_as_unread.dart';

/// Mock API instance with demo delay for skeleton visibility.
final mockNoticeApiProvider = Provider<MockNoticeApi>((ref) {
  return MockNoticeApi(
    useDemoDelay: true, // 5s delay for loading skeleton demo
    normalDelay: const Duration(milliseconds: 500),
  );
});

/// Remote data source provider.
final noticeRemoteDataSourceProvider = Provider<NoticeRemoteDataSource>((ref) {
  return NoticeRemoteDataSourceImpl(ref.watch(mockNoticeApiProvider));
});

/// SharedPreferences provider — overridden in main.dart and tests.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'SharedPreferences must be overridden in ProviderScope',
  );
});

/// Local data source provider.
final noticeLocalDataSourceProvider = Provider<NoticeLocalDataSource>((ref) {
  return NoticeLocalDataSourceImpl(ref.watch(sharedPreferencesProvider));
});

/// Repository provider.
final noticeRepositoryProvider = Provider<NoticeRepository>((ref) {
  final remote = ref.watch(noticeRemoteDataSourceProvider);
  final local = ref.watch(noticeLocalDataSourceProvider);
  final mockApi = ref.watch(mockNoticeApiProvider);
  return NoticeRepositoryImpl(remote: remote, local: local, mockApi: mockApi);
});

/// Use case providers.
final getNoticesProvider = Provider<GetNotices>((ref) {
  return const GetNotices();
});

final markNoticeAsReadProvider = Provider<MarkNoticeAsRead>((ref) {
  return const MarkNoticeAsRead();
});

final markNoticeAsUnreadProvider = Provider<MarkNoticeAsUnread>((ref) {
  return const MarkNoticeAsUnread();
});

final markAllNoticesAsReadProvider = Provider<MarkAllNoticesAsRead>((ref) {
  return const MarkAllNoticesAsRead();
});

/// Function signature for opening external attachment links.
typedef AttachmentLinkLauncher = Future<bool> Function(Uri uri);

/// Injectable launcher for opening notice attachment links gracefully.
final attachmentLinkLauncherProvider = Provider<AttachmentLinkLauncher>((ref) {
  return (Uri uri) async {
    try {
      if (!await canLaunchUrl(uri)) return false;
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  };
});
