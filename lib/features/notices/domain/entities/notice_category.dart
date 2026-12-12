/// Category of a notice, matching the mock JSON `category` field.
enum NoticeCategory {
  classes('classes'),
  exams('exams'),
  general('general');

  const NoticeCategory(this.value);

  /// Raw string value used in the mock API JSON.
  final String value;

  static NoticeCategory fromValue(String value) {
    for (final category in NoticeCategory.values) {
      if (category.value == value) {
        return category;
      }
    }
    throw ArgumentError.value(value, 'value', 'Unknown notice category');
  }
}
