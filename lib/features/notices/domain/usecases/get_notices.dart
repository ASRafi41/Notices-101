/// Use case to fetch notices, optionally filtered by category.
///
/// Pure Dart, no Flutter, no Dio dependencies.
import '../entities/notice.dart';
import '../entities/notice_category.dart';
import '../repositories/notice_repository.dart';

class GetNotices {
  const GetNotices({this.filter});

  /// Optional filter (all / unread / category).
  final NoticeCategory? filter;

  /// Execute the use case.
  Future<List<Notice>> call(NoticeRepository repository) async {
    return repository.getNotices(filter: filter);
  }
}