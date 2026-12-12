/// Use case to mark a single notice as read.
///
/// Pure Dart, no Flutter, no Dio dependencies.
import '../repositories/notice_repository.dart';

class MarkNoticeAsRead {
  const MarkNoticeAsRead();

  /// Execute the use case.
  Future<void> call(NoticeRepository repository, String noticeId) async {
    await repository.markAsRead(noticeId);
  }
}
