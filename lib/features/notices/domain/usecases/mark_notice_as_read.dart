/// Use case to mark a single notice as read.
///
/// Pure Dart, no Flutter, no Dio dependencies.
import '../repositories/notice_repository.dart';

class MarkNoticeAsRead {
  final String noticeId;

  const MarkNoticeAsRead(this.noticeId);

  /// Execute the use case.
  Future<void> call(NoticeRepository repository) async {
    await repository.markAsRead(noticeId);
  }
}