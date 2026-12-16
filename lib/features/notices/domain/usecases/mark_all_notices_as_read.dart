import 'package:notice_101/features/notices/domain/repositories/notice_repository.dart';

/// Use case to mark all notices as read.
///
/// Pure Dart, no Flutter, no Dio dependencies.
class MarkAllNoticesAsRead {
  const MarkAllNoticesAsRead();

  /// Execute the use case.
  Future<void> call(NoticeRepository repository) async {
    await repository.markAllAsRead();
  }
}
