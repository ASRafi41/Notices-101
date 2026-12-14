import 'mock_notice_api.dart';
import 'package:notice_101/features/notices/data/models/notice_model.dart';

/// Remote data source for notices using the plain mock API.
class NoticeRemoteDataSourceImpl implements NoticeRemoteDataSource {
  final MockNoticeApi mockApi;

  NoticeRemoteDataSourceImpl(this.mockApi);

  @override
  Future<List<NoticeModel>> getNotices({String? filter}) async {
    return mockApi.getNotices(filter: filter);
  }

  @override
  Future<NoticeModel> markAsRead(String id) async {
    return mockApi.markAsRead(id);
  }

  @override
  Future<NoticeModel> markAsUnread(String id) async {
    return mockApi.markAsUnread(id);
  }

  @override
  Future<int> markAllAsRead() async {
    return mockApi.markAllAsRead();
  }
}

/// Abstract interface for notice remote data source.
abstract class NoticeRemoteDataSource {
  Future<List<NoticeModel>> getNotices({String? filter});
  Future<NoticeModel> markAsRead(String id);
  Future<NoticeModel> markAsUnread(String id);
  Future<int> markAllAsRead();
}
