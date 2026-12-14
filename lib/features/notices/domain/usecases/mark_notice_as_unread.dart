import 'package:notice_101/features/notices/domain/repositories/notice_repository.dart';

/// Use case to mark a single notice as unread.
///
/// Pure Dart, no Flutter, no Dio dependencies.
class MarkNoticeAsUnread {
  const MarkNoticeAsUnread();

  Future<void> call(NoticeRepository repository, String noticeId) {
    return repository.markAsUnread(noticeId);
  }
}
