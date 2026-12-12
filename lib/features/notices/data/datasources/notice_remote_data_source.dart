import '../models/notice_model.dart';
import 'mock_api_data_source.dart';

/// Remote data source for notices.
abstract class NoticeRemoteDataSource {
  Future<List<NoticeModel>> getNotices({String? filter});
  Future<NoticeModel> markAsRead(String id);
  Future<int> markAllAsRead();
}

/// Implementation using MockApiDataSource.
class NoticeRemoteDataSourceImpl implements NoticeRemoteDataSource {
  final MockApiDataSource mockApi;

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
  Future<int> markAllAsRead() async {
    return mockApi.markAllAsRead();
  }
}
