import 'notice_category.dart';

/// Immutable notice entity.
///
/// Pure Dart — no Flutter, Dio, or SharedPreferences dependencies.
/// Field names map to the mock API JSON schema:
/// `id`, `category`, `title_en`, `title_bn`, `body_en`, `body_bn`,
/// `published_at`, `is_read`.
class Notice {
  const Notice({
    required this.id,
    required this.category,
    required this.titleEn,
    required this.titleBn,
    required this.bodyEn,
    required this.bodyBn,
    required this.publishedAt,
    required this.isRead,
    this.attachmentUrl,
  });

  /// Unique notice identifier, e.g. `n_001`.
  final String id;

  /// Notice category.
  final NoticeCategory category;

  /// English title.
  final String titleEn;

  /// Bangla title.
  final String titleBn;

  /// English body text.
  final String bodyEn;

  /// Bangla body text.
  final String bodyBn;

  /// Published time as shown in the mock API (e.g. `09:45:00`).
  final String publishedAt;

  /// Whether the notice has been read.
  final bool isRead;

  /// Optional attachment link (bonus feature).
  final String? attachmentUrl;

  /// Returns a copy with the given fields replaced.
  Notice copyWith({
    String? id,
    NoticeCategory? category,
    String? titleEn,
    String? titleBn,
    String? bodyEn,
    String? bodyBn,
    String? publishedAt,
    bool? isRead,
    String? attachmentUrl,
  }) {
    return Notice(
      id: id ?? this.id,
      category: category ?? this.category,
      titleEn: titleEn ?? this.titleEn,
      titleBn: titleBn ?? this.titleBn,
      bodyEn: bodyEn ?? this.bodyEn,
      bodyBn: bodyBn ?? this.bodyBn,
      publishedAt: publishedAt ?? this.publishedAt,
      isRead: isRead ?? this.isRead,
      attachmentUrl: attachmentUrl ?? this.attachmentUrl,
    );
  }

  /// Returns a copy marked as read or unread.
  Notice withRead(bool read) => copyWith(isRead: read);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Notice &&
          other.id == id &&
          other.category == category &&
          other.titleEn == titleEn &&
          other.titleBn == titleBn &&
          other.bodyEn == bodyEn &&
          other.bodyBn == bodyBn &&
          other.publishedAt == publishedAt &&
          other.isRead == isRead &&
          other.attachmentUrl == attachmentUrl;

  @override
  int get hashCode => Object.hash(
        id,
        category,
        titleEn,
        titleBn,
        bodyEn,
        bodyBn,
        publishedAt,
        isRead,
        attachmentUrl,
      );

  @override
  String toString() =>
      'Notice(id: $id, category: ${category.value}, isRead: $isRead)';
}
