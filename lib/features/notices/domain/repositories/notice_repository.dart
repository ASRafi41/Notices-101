/// Abstract contract for the notices data source.
///
/// No Flutter or Dio dependency. Implementations in the data layer
/// must satisfy this contract exactly.
import 'package:notice_101/features/notices/domain/entities/notice.dart';
import 'package:notice_101/features/notices/domain/entities/notice_category.dart';

abstract class NoticeRepository {
  /// Initialize the repository (e.g., load local flags, hydrate API)
  Future<void> initialize();

  /// Fetch all notices (or filtered).
  ///
  /// [filter] can be null (all) or `NoticeCategory.unread` for unread only.
  /// Returns a list of notices with their current read state.
  Future<List<Notice>> getNotices({NoticeCategory? filter});

  /// Mark a single notice as read.
  Future<void> markAsRead(String noticeId);

  /// Mark a single notice as unread.
  Future<void> markAsUnread(String noticeId);

  /// Mark all notices as read.
  Future<void> markAllAsRead();
}
