# Notice 101

A Flutter notice board application for 10MinuteSchool assessment.

## Overview

Students see notices on a single screen. Unread notices stand out, and tapping a notice opens it in place (expands the card) and marks it read instantly. A failed save rolls back kindly with a retry snackbar.

## Features

- **Fetch notices** through a repository from a mock API (local JSON with 5-second delay)
- **Filter chips**: All / Unread (with unread count badge)
- **Pull-to-refresh** with skeleton loading states
- **Optimistic mark-as-read** (on open) and **Mark all read**, both with rollback on failure
- **Expand in place** to show full notice text — no separate detail screen
- **Read state persistence** via local storage (survives app restart)
- **Loading, Empty, and Error states** with retry
- **Category filter chips** (bonus)
- **Swipe to mark read/unread with undo** (bonus)
- **Attachment chip** for notices with links (bonus)

## Stack

- Flutter 3.35.4 (stable)
- Dart 3.9.2
- `flutter_riverpod` with `riverpod_annotation` (codegen)
- `go_router` for navigation
- `dio` for HTTP (with mock adapter)
- `freezed` for immutable data models
- `json_serializable` for JSON serialization
- `easy_localization` for Bangla & English
- `shared_preferences` for local storage

## Project Structure

```
lib/
├── main.dart
├── features/
│   ├── notices/
│   │   ├── data/
│   │   │   ├── models/
│   │   │   ├── repositories/
│   │   │   └── datasources/
│   │   ├── domain/
│   │   │   ├── entities/
│   │   │   └── repositories/
│   │   └── presentation/
│   │       ├── pages/
│   │       ├── widgets/
│   │       └── providers/
│   └── settings/
└── core/
    ├── theme/
    ├── routing/
    ├── localization/
    └── di/
```

## How to Run

```bash
# Install dependencies
flutter pub get

# Generate code (Riverpod, Freezed, JSON)
dart run build_runner build --delete-conflicting-outputs

# Run the app
flutter run
```

## Development

### Code Generation

After modifying models/providers:
```bash
dart run build_runner build --delete-conflicting-outputs
```

For watching:
```bash
dart run build_runner watch --delete-conflicting-outputs
```

### Analysis

```bash
flutter analyze
```

### Formatting

```bash
dart format .
```

## Key Decisions

| Decision | Rationale |
|----------|-----------|
| Feature-first folders | Scales better than layer-first; screens don't import data layer |
| Riverpod codegen | Less boilerplate, compile-time safety |
| Freezed + JSON serializable | Immutable models, strict serialization |
| Mock API with 5s delay | Visible skeleton loading, realistic UX |
| Optimistic updates + rollback | Instant feedback, graceful failure |
| Local storage for read state | Survives restart, no backend needed |

## What Was Cut / Deferred

- Real backend integration
- Push notifications
- Notice search
- Dark mode theming beyond seed colors
- Comprehensive test coverage (unit/widget/integration)

## With More Time

- Add unit tests for repository and providers
- Add widget tests for all states
- Add integration test for full user flow
- Implement swipe actions with Dismissible
- Add attachment handling
- Improve accessibility (semantics, contrast)
- Add notice categories with localized names
- Implement proper error logging/analytics

## AI Usage Log

See [docs/ai_usage_log.md](docs/ai_usage_log.md) for all prompts used during development.

## License

Private project for 10MinuteSchool assessment.