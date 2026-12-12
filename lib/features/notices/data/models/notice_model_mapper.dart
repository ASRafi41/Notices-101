import '../../domain/entities/notice.dart';
import '../../domain/entities/notice_category.dart';
import '../models/notice_model.dart';

/// Mapper to convert data model to domain entity.
extension NoticeModelMapper on NoticeModel {
  Notice toDomain() {
    return Notice(
      id: id,
      category: NoticeCategory.fromValue(category),
      titleEn: titleEn,
      titleBn: titleBn,
      bodyEn: bodyEn,
      bodyBn: bodyBn,
      publishedAt: publishedAt,
      isRead: isRead,
      attachmentUrl: attachmentUrl,
    );
  }
}
