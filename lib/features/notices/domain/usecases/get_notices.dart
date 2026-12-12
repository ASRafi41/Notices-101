/// Use case to fetch notices, optionally filtered by category or read status.
///
/// Pure Dart, no Flutter, no Dio dependencies.
import '../entities/notice.dart';
import '../entities/notice_category.dart';
import '../repositories/notice_repository.dart';

enum NoticeFilterType {
  all,
  unread,
  category,
}

class GetNotices {
  const GetNotices();

  /// Execute the use case.
  Future<List<Notice>> call(
    NoticeRepository repository, {
    NoticeFilterType filterType = NoticeFilterType.all,
    NoticeCategory? category,
  }) async {
    final notices = await repository.getNotices(filter: category);

    switch (filterType) {
      case NoticeFilterType.unread:
        return notices.where((n) => !n.isRead).toList();
      case NoticeFilterType.category:
        return category != null
            ? notices.where((n) => n.category == category).toList()
            : notices;
      case NoticeFilterType.all:
      default:
        return notices;
    }
  }
}