# Notice 101

A single-screen Flutter notice board application built for the **10MinuteSchool** engineering assessment. Students can browse notices, filter by read status or category, expand cards in place to read full details, and toggle read states with instant optimistic updates and graceful rollback on failure.

## Download APK

- **[Download Android Release APK (Google Drive)](https://drive.google.com/file/d/12-DjJy7VUBadfQil4ScyiYJ7i0iBqONE/view?usp=sharing)**

---

## Features

- **Single-Screen Notice Board**: Tapping a notice expands it in place to reveal the full content—no separate detail screen needed.
- **Optimistic Updates & Rollback**: Marking a notice as read/unread or using **Mark all read** updates the UI immediately; failed saves automatically roll back and surface a retry snackbar.
- **Filtering & Badges**: Filter by **All** / **Unread** (with a live unread count badge) and by category (`Classes`, `Exams`, `General`).
- **Swipe Actions with Undo**: Swipe notices to toggle read/unread status with an undo snackbar.
- **Attachments**: Notices with external links render an interactive attachment chip powered by `url_launcher`.
- **Offline Persistence**: Read states are persisted locally via `shared_preferences` and survive app restarts.
- **Loading, Empty & Error States**: Pull-to-refresh, skeleton shimmer loading cards, empty state views, and retryable error states.
- **Bilingual & Themeable**: Full English (`en`) and Bangla (`bn`) localization using `easy_localization` (with bundled `NotoSans` and `NotoSansBengali` fonts), plus Light and Dark themes.
- **Built-in Demo Controls**: In-app bottom sheet to toggle language, dark mode, 5s demo loading delay, simulated empty/error loads, simulated save failures, and state reset.

---

## Tech Stack

- **Framework**: Flutter (`Dart ^3.9.2`)
- **State Management**: `flutter_riverpod` + `riverpod_annotation` / `riverpod_generator`
- **Routing**: `go_router`
- **Models & Serialization**: `freezed` + `json_serializable`
- **Networking / Mock API**: `dio` (error types) + in-memory `MockNoticeApi` backed by `assets/mock/notices.json`
- **Local Storage**: `shared_preferences`
- **Localization**: `easy_localization` (`en`, `bn`)
- **Testing**: `flutter_test`, `mocktail`

---

## How to Run

### Prerequisites

- Flutter SDK (compatible with Dart `^3.9.2`)
- Android Studio / Xcode / Chrome (for your target platform)

### Setup & Launch

```bash
# 1. Install dependencies
flutter pub get

# 2. Generate Riverpod, Freezed, and JSON serialization code
dart run build_runner build --delete-conflicting-outputs

# 3. Run the application
flutter run
```

### Verification & Tooling

```bash
# Run all unit and widget tests
flutter test

# Run static analysis
flutter analyze

# Format codebase
dart format .

# Watch mode during active development
dart run build_runner watch --delete-conflicting-outputs
```

---

## Project Structure

```text
lib/
├── main.dart                                 # App entry point, SharedPreferences & EasyLocalization setup
├── app.dart                                  # MaterialApp.router, GoRouter, theme & locale wiring
├── core/
│   ├── constants/app_constants.dart          # Brand colors, app metadata, category keys
│   ├── localization/locale_controller.dart   # Riverpod controller for en/bn locale switching
│   └── theme/                                # AppTheme (light/dark), colors, spacing, radius, typography
└── features/
    └── notices/
        ├── data/
        │   ├── datasources/                  # MockNoticeApi, remote & local (SharedPreferences) data sources
        │   ├── models/                       # Freezed NoticeModel & domain mapper
        │   └── repositories/                 # NoticeRepositoryImpl combining remote + local read state
        ├── domain/
        │   ├── entities/                     # Notice entity & NoticeCategory enum
        │   ├── failures/                     # Typed NoticeFailure union
        │   ├── repositories/                 # NoticeRepository interface
        │   └── usecases/                     # GetNotices, MarkNoticeAsRead/Unread, MarkAllNoticesAsRead
        └── presentation/
            ├── providers/                    # NoticeNotifier, NoticeState, manual DI providers
            ├── screens/                      # NoticesScreen
            └── widgets/                      # NoticeCard, filters, skeletons, snackbars, DemoControlsSheet
```

Test coverage lives in `test/` across `mock_api_test.dart`, `notice_notifier_test.dart`, `notice_optimistic_test.dart`, `notice_persistence_test.dart`, `notice_bonus_features_test.dart`, and `widget_test.dart`.

---

## Key Decisions

| Decision | Rationale |
| --- | --- |
| **Feature-first Clean Architecture** | Keeps `domain` independent of Flutter/data sources and makes `notices` self-contained and easy to scale. |
| **Riverpod + Code Generation** | Provides compile-time safe dependency injection, clean async state handling, and straightforward test overrides. |
| **Freezed + `json_serializable`** | Guarantees immutable entities/states, value equality for diffing, and strict JSON parsing. |
| **Plain `MockNoticeApi` over a Dio interceptor** | Simpler and more deterministic for simulating 500ms/5s delays, one-shot load errors, empty states, and save failures without HTTP adapter boilerplate. |
| **Optimistic UI with Snapshot Rollback** | Gives students instant feedback when opening or swiping notices while safely reverting state and offering a retry action if persistence/API fails. |
| **Expand-in-place Notice Cards** | Reduces navigation friction for short-to-medium announcements compared to pushing a separate detail route. |
| **Local Read-State Persistence** | Merging `SharedPreferences` read IDs in the repository ensures read status survives app restarts even with a stateless mock JSON source. |

---

## What Was Cut

To stay focused on a polished, reliable core experience within the assessment timeframe, the following were intentionally excluded:

- **Live Backend Integration**: Uses local JSON (`assets/mock/notices.json`) and `MockNoticeApi` rather than a production REST/GraphQL server.
- **Search & Sorting**: Filtering is scoped to read status (`All` / `Unread`) and category chips; free-text search and custom sort orders were cut.
- **Pagination / Infinite Scroll**: Loads the full mock notice list in one request.
- **Push Notifications & Deep Linking**: `go_router` is wired for future routes, but background push notifications and notice deep links were omitted.
- **In-App Attachment Viewer / Caching**: Attachment links open externally via `url_launcher` rather than rendering an in-app PDF/web viewer or caching files offline.
- **Authentication & Role-Based Feeds**: Assumes a single student feed without login or course-specific targeting.

---

## What I Would Do With More Time

1. **Real API & Offline-First Sync Queue**: Connect `NoticeRemoteDataSource` to a live backend via `Dio`, add HTTP caching/ETags, and queue failed read/unread mutations to retry automatically when connectivity returns.
2. **Search & Pagination**: Add debounced keyword search, date-range filtering, and cursor-based pagination for large notice feeds.
3. **Push Notifications & Deep Links**: Integrate Firebase Cloud Messaging (FCM) with `go_router` deep links to open and highlight a specific notice directly from a notification tap.
4. **Expanded Testing & CI**: Add golden screenshot tests for Light/Dark and English/Bangla layouts, end-to-end integration tests, and a GitHub Actions workflow running `flutter analyze` and `flutter test` on every PR.
5. **Accessibility & Rich Attachments**: Run a full TalkBack/VoiceOver semantics and contrast audit, and add an in-app preview sheet for PDF/image attachments.
