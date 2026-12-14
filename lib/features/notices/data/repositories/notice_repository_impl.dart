import 'package:notice_101/features/notices/data/datasources/mock_notice_api.dart';
import 'package:notice_101/features/notices/data/datasources/notice_local_data_source.dart';
import 'package:notice_101/features/notices/data/datasources/notice_remote_data_source.dart';
import 'package:notice_101/features/notices/data/models/notice_model_mapper.dart';
import 'package:notice_101/features/notices/domain/entities/notice.dart';
import 'package:notice_101/features/notices/domain/entities/notice_category.dart';
import 'package:notice_101/features/notices/domain/failures/notice_failure.dart';
import 'package:notice_101/features/notices/domain/repositories/notice_repository.dart';

/// Repository implementation coordinating remote and local data sources.
class NoticeRepositoryImpl implements NoticeRepository {
  final NoticeRemoteDataSource remote;
  final NoticeLocalDataSource local;
  final MockNoticeApi mockApi;

  NoticeRepositoryImpl({
    required this.remote,
    required this.local,
    required this.mockApi,
  });

  /// Initialize the repository: ensure mock API is loaded, then hydrate local flags.
  @override
  Future<void> initialize() async {
    await mockApi.ensureInitialized();
    final localFlags = await local.getReadFlags();
    mockApi.loadState(localFlags);
  }

  /// Fetch notices with reconciliation of local read flags (local-wins-for-read).
  @override
  Future<List<Notice>> getNotices({NoticeCategory? filter}) async {
    final filterValue = filter?.value;
    try {
      final localFlags = await local.getReadFlags();
      await mockApi.ensureInitialized();
      mockApi.syncWithLocal(localFlags);

      final models = await remote.getNotices(filter: filterValue);

      return models.map((model) {
        final entity = model.toDomain();
        return localFlags.containsKey(entity.id)
            ? entity.withRead(localFlags[entity.id]!)
            : entity;
      }).toList();
    } catch (e) {
      throw NoticeFetchFailure(message: e.toString());
    }
  }

  @override
  Future<void> markAsRead(String noticeId) async {
    try {
      await remote.markAsRead(noticeId);

      // Persist only after remote save succeeds.
      final localFlags = await local.getReadFlags();
      localFlags[noticeId] = true;
      await local.saveReadFlags(localFlags);
    } catch (e) {
      throw NoticeMarkReadFailure(noticeId: noticeId, message: e.toString());
    }
  }

  @override
  Future<void> markAsUnread(String noticeId) async {
    try {
      await remote.markAsUnread(noticeId);

      // Persist explicit unread state only after remote save succeeds.
      final localFlags = await local.getReadFlags();
      localFlags[noticeId] = false;
      await local.saveReadFlags(localFlags);
    } catch (e) {
      throw NoticeMarkUnreadFailure(noticeId: noticeId, message: e.toString());
    }
  }

  @override
  Future<void> markAllAsRead() async {
    try {
      await remote.markAllAsRead();

      // Persist all current notice IDs as read only after remote save succeeds.
      final localFlags = await local.getReadFlags();
      for (final notice in mockApi.currentNotices) {
        localFlags[notice.id] = true;
      }
      await local.saveReadFlags(localFlags);
    } catch (e) {
      throw NoticeMarkAllReadFailure(message: e.toString());
    }
  }
}
