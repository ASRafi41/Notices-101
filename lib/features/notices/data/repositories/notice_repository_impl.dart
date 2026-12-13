import 'package:notice_101/features/notices/domain/entities/notice.dart';
import 'package:notice_101/features/notices/domain/entities/notice_category.dart';
import 'package:notice_101/features/notices/domain/failures/notice_failure.dart';
import 'package:notice_101/features/notices/domain/repositories/notice_repository.dart';
import 'package:notice_101/features/notices/data/datasources/notice_local_data_source.dart';
import 'package:notice_101/features/notices/data/datasources/notice_remote_data_source.dart';
import 'package:notice_101/features/notices/data/models/notice_model_mapper.dart';

/// Repository implementation coordinating remote and local data sources.
class NoticeRepositoryImpl implements NoticeRepository {
  final NoticeRemoteDataSource remote;
  final NoticeLocalDataSource local;

  NoticeRepositoryImpl({required this.remote, required this.local});

  @override
  Future<List<Notice>> getNotices({NoticeCategory? filter}) async {
    final filterValue = filter?.value;
    try {
      final models = await remote.getNotices(filter: filterValue);
      final localFlags = local.getReadFlags();

      // Merge local read flags with remote data
      return models
          .map((model) {
            final entity = model.toDomain();
            final localIsRead = localFlags[entity.id] ?? false;
            return localIsRead ? entity.withRead(true) : entity;
          })
          .toList();
    } catch (e) {
      throw NoticeFetchFailure(message: e.toString());
    }
  }

  @override
  Future<void> markAsRead(String noticeId) async {
    try {
      await remote.markAsRead(noticeId);

      // Update local storage
      final localFlags = local.getReadFlags();
      localFlags[noticeId] = true;
      await local.saveReadFlags(localFlags);
    } catch (e) {
      throw NoticeMarkReadFailure(noticeId: noticeId, message: e.toString());
    }
  }

  @override
  Future<void> markAllAsRead() async {
    try {
      await remote.markAllAsRead();

      // Update all local flags
      final allNotices = await getNotices();
      final localFlags = <String, bool>{};
      for (final notice in allNotices) {
        localFlags[notice.id] = true;
      }
      await local.saveReadFlags(localFlags);
    } catch (e) {
      throw NoticeMarkAllReadFailure(message: e.toString());
    }
  }
}
