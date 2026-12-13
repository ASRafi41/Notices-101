import 'package:notice_101/features/notices/domain/entities/notice.dart';
import 'package:notice_101/features/notices/domain/entities/notice_category.dart';
import 'package:notice_101/features/notices/data/models/notice_model.dart';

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
