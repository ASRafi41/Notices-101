import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:notice_101/features/notices/domain/entities/notice.dart';
import 'package:notice_101/features/notices/domain/failures/notice_failure.dart';

part 'notice_state.freezed.dart';

/// Immutable state for the notice list screen.
@freezed
sealed class NoticeState with _$NoticeState {
  const factory NoticeState.loading({
    @Default(NoticeFilter.all) NoticeFilter filter,
    @Default(0) int unreadCount,
  }) = NoticeLoading;

  const factory NoticeState.data({
    required List<Notice> notices,
    required int unreadCount,
    required NoticeFilter filter,
    required Set<String> expandedIds,
    NoticeFailure? snackbarFailure,
    String? snackbarMessage,
    String? retryAction,
    String? failedNoticeId,
    String? undoNoticeId,
    bool? undoPreviousIsRead,
  }) = NoticeData;

  const factory NoticeState.empty({
    required NoticeFilter filter,
  }) = NoticeEmpty;

  const factory NoticeState.error({
    required NoticeFailure failure,
    required NoticeFilter filter,
    required Set<String> expandedIds,
    String? snackbarMessage,
    String? retryAction,
  }) = NoticeError;
}

/// Filter type for the notice list.
enum NoticeFilter {
  all('all'),
  unread('unread'),
  exams('exams'),
  classes('classes'),
  general('general');

  const NoticeFilter(this.value);
  final String value;
}

extension NoticeStateExtensions on NoticeState {
  bool get isLoading => this is NoticeLoading;
  bool get isData => this is NoticeData;
  bool get isEmpty => this is NoticeEmpty;
  bool get isError => this is NoticeError;

  List<Notice> get notices => when(
        data: (notices, _, _, _, _, _, _, _, _, _) => notices,
        empty: (_) => [],
        error: (_, _, _, _, _) => [],
        loading: (_, _) => [],
      );

  int get unreadCount => when(
        data: (_, unreadCount, _, _, _, _, _, _, _, _) => unreadCount,
        empty: (_) => 0,
        error: (_, _, _, _, _) => 0,
        loading: (_, unreadCount) => unreadCount,
      );

  NoticeFilter get filter => when(
        data: (_, _, filter, _, _, _, _, _, _, _) => filter,
        empty: (filter) => filter,
        error: (_, filter, _, _, _) => filter,
        loading: (filter, _) => filter,
      );

  Set<String> get expandedIds => when(
        data: (_, _, _, expandedIds, _, _, _, _, _, _) => expandedIds,
        empty: (_) => <String>{},
        error: (_, _, expandedIds, _, _) => expandedIds,
        loading: (_, _) => <String>{},
      );

  NoticeError? get asError => maybeWhen(
        error: (failure, filter, expandedIds, snackbarMessage, retryAction) =>
            NoticeError(
          failure: failure,
          filter: filter,
          expandedIds: expandedIds,
          snackbarMessage: snackbarMessage,
          retryAction: retryAction,
        ),
        orElse: () => null,
      );

  NoticeData? get asData => maybeWhen(
        data: (
          notices,
          unreadCount,
          filter,
          expandedIds,
          snackbarFailure,
          snackbarMessage,
          retryAction,
          failedNoticeId,
          undoNoticeId,
          undoPreviousIsRead,
        ) =>
            NoticeData(
          notices: notices,
          unreadCount: unreadCount,
          filter: filter,
          expandedIds: expandedIds,
          snackbarFailure: snackbarFailure,
          snackbarMessage: snackbarMessage,
          retryAction: retryAction,
          failedNoticeId: failedNoticeId,
          undoNoticeId: undoNoticeId,
          undoPreviousIsRead: undoPreviousIsRead,
        ),
        orElse: () => null,
      );
}
