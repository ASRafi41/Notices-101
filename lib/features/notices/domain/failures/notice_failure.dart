/// Domain failures for the notices feature.
///
/// These represent business-level failures surfaced to the presentation
/// layer — no raw exceptions cross the domain boundary.
sealed class NoticeFailure {
  const NoticeFailure();
}

/// Fetching notices failed (network, server, or unexpected error).
class NoticeFetchFailure extends NoticeFailure {
  const NoticeFetchFailure({this.message});

  final String? message;
}

/// Marking a single notice as read failed.
class NoticeMarkReadFailure extends NoticeFailure {
  const NoticeMarkReadFailure({required this.noticeId, this.message});

  final String noticeId;
  final String? message;
}

/// Marking a single notice as unread failed.
class NoticeMarkUnreadFailure extends NoticeFailure {
  const NoticeMarkUnreadFailure({required this.noticeId, this.message});

  final String noticeId;
  final String? message;
}

/// Marking all notices as read failed.
class NoticeMarkAllReadFailure extends NoticeFailure {
  const NoticeMarkAllReadFailure({this.message});

  final String? message;
}
