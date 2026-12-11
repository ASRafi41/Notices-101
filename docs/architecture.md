# Notice 101 Architecture Documentation

## Architecture Style

**Feature-First Clean Architecture with Repository Pattern**

```
lib/
├── main.dart
├── features/
│   └── notices/
│       ├── data/
│       │   ├── models/
│       │   ├── repositories/
│       │   └── datasources/
│       ├── domain/
│       │   ├── entities/
│       │   ├── repositories/
│       │   └── usecases/
│       └── presentation/
│           ├── pages/
│           ├── widgets/
│           └── providers/
└── core/
    ├── constants/
    ├── errors/
    ├── localization/
    ├── network/
    ├── storage/
    ├── theme/
    └── utils/
```

## Dependency Direction

```
Presentation → Domain → Data
```

- **Presentation layer** depends only on Domain (entities, repository interfaces, usecases)
- **Domain layer** has zero external dependencies (pure Dart)
- **Data layer** implements Domain repository interfaces
- **Core** utilities are shared across features

## Layer Responsibilities

### Presentation Layer (`features/notices/presentation`)

**Responsibilities:**
- UI rendering (pages, widgets)
- State management via Riverpod providers
- User input handling (taps, swipes, pull-to-refresh)
- Localization via `easy_localization`
- Theme consumption

**Components:**
- `NoticeListPage` — main screen with filter chips, list, pull-to-refresh
- `NoticeCard` — collapsible/expandable notice card
- `FilterChips` — All / Unread / Category chips
- `providers/` — Riverpod state notifiers for notices, filters, loading, error states

### Domain Layer (`features/notices/domain`)

**Responsibilities:**
- Business logic (pure Dart, no framework dependencies)
- Entity definitions
- Repository interfaces (contracts)
- Use cases (single-responsibility operations)

**Components:**
- `Notice` entity — id, category, title_en, title_bn, body_en, body_bn, published_at, is_read
- `NoticeCategory` enum — classes, exams, general
- `NoticeRepository` interface — `getNotices(filter)`, `markAsRead(id)`, `markAllAsRead()`
- `GetNoticesUseCase`, `MarkAsReadUseCase`, `MarkAllAsReadUseCase`

### Data Layer (`features/notices/data`)

**Responsibilities:**
- External communication (mock API)
- Local persistence
- Repository implementation
- Data source abstraction (remote + local)

**Components:**
- `NoticeModel` — Freezed model with JSON serialization
- `MockApiDataSource` — Dio with mock adapter (5s delay, debug fail switch)
- `LocalStorageDataSource` — `shared_preferences` for read flags
- `NoticeRepositoryImpl` — implements `NoticeRepository`, coordinates remote + local

## Repository Pattern

```
Domain: NoticeRepository (interface)
    ↑ implements
Data: NoticeRepositoryImpl
    ├── MockApiDataSource (remote)
    └── LocalStorageDataSource (local)
```

- Single source of truth for notice data
- Repository handles merge of remote + local read state
- Enables unit testing with fake implementations

## Riverpod State Management

**Generated providers (`riverpod_annotation`):**

```dart
@riverpod
class NoticeListNotifier extends _$NoticeListNotifier {
  // State: AsyncValue<List<Notice>>
  // Actions: load(), refresh(), markAsRead(id), markAllAsRead()
}

@riverpod
class FilterNotifier extends _$FilterNotifier {
  // State: NoticeFilter (all | unread | category)
}

@riverpod
class UnreadCountProvider extends _$UnreadCountProvider {
  // Computed from NoticeListNotifier state
}
```

- `@riverpod` classes for mutable state with built-in loading/error handling
- Computed providers for derived state (unread count)
- Family providers for per-notice optimistic updates

## Mock API Communication

**Data Source:** `MockApiDataSource`

- Dio client with `MockAdapter` (intercepts requests)
- 5-second artificial delay on `GET /notices`
- Debug flag: `shouldFailNextLoad` / `shouldFailNextSave`
- In-memory notice store persists read flags during session

**Endpoints:**
- `GET /notices?filter={all|unread}` → `{ server_time, notices }`
- `POST /notices/{id}/read` → `{ id, is_read: true }`
- `POST /notices/read-all` → `{ updated: count }`

## Local Persistence

**Data Source:** `LocalStorageDataSource`

- Uses `shared_preferences`
- Key: `notice_read_flags` → `Map<String, bool>` (id → is_read)
- Loaded on app start, merged with mock API response
- Updated on every successful mark-as-read

## Optimistic Update Flow

```
User taps notice
      │
      ▼
UI: Card expands instantly, shows full text, unread badge decrements
      │
      ▼
Notifier: Apply optimistic update to state (mark local copy as read)
      │
      ▼
Repository: markAsRead(id) → MockApiDataSource.POST
      │
      ├── Success ──► LocalStorageDataSource.save(flags) ──► Done
      │
      └── Failure ──► Rollback: revert state to unread
                       │
                       ▼
                   Show snackbar: "Couldn't mark as read. RETRY"
```

## Rollback Flow

```
Save fails (network error / mock debug flag)
      │
      ▼
Repository catches error
      │
      ▼
Notifier reverts optimistic state (is_read = false)
      │
      ▼
UI: Card shows unread again, badge increments
      │
      ▼
SnackbarService.show("Couldn't mark as read", action: "RETRY")
      │
      ▼
User taps RETRY ──► Re-execute markAsRead(id)
```

**Double-tap protection:**
- Notifier tracks `pendingIds: Set<String>`
- If `id in pendingIds`, ignore tap
- Clear on success or rollback completion

## Required vs Optional Features

### Required (Must Have)
1. Notice list with filter chips (All/Unread) + unread count badge
2. Pull-to-refresh with skeleton loading
3. Empty state ("You're all caught up" for unread)
4. Error state with Retry
5. Tap to expand in place + optimistic mark-as-read
6. Mark All Read (optimistic + rollback)
7. Read state survives restart (local storage)
8. Bangla/English localization
9. Light/dark theme
10. Mock API with 5s delay + debug fail switch

### Optional (Bonus)
1. Category filter chips
2. Swipe to mark read/unread with undo
3. Attachment chip for links in notice body