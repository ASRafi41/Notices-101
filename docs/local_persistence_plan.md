# Local Persistence and Synchronization Plan

## Overview
This document describes the local persistence and synchronization strategy for the Notice 101 app's read state management using SharedPreferences.

## Architecture Overview

```
┌─────────────────┐     ┌──────────────────┐     ┌─────────────────┐
│   SharedPrefs   │◄───►│ NoticeRepository │◄───►│  MockNoticeApi  │
│  (Persistent)   │     │  (Coordinator)   │     │   (In-Memory)   │
└─────────────────┘     └──────────────────┘     └─────────────────┘
        ▲                        ▲                       ▲
        │                        │                       │
        │ Local read flags       │ Load/sync state       │ In-memory notice state
        │ (durable)              │ (coordinator)         │ (ephemeral)
        └────────────────────────┴───────────────────────┘
```

## Data Flow

### Startup Flow
1. **Initialize SharedPreferences** - Load persisted read flags
2. **Hydrate Mock API** - `MockNoticeApi.loadState(localFlags)` restores read state
3. **Fetch Notices** - Repository fetches from remote (mock API)
4. **Reconcile** - Merge local read flags with server data (local wins for read)
5. **Publish State** - Update UI with reconciled data
6. **Recalculate Unread** - Compute unread count from final state

### Read/Write Flow
1. **User marks notice as read** → Optimistic UI update → API call → Persist locally
2. **User marks all as read** → Optimistic UI update → API call → Persist all flags
3. **Failure** → Rollback UI → Show snackbar with Retry → Do NOT persist failed state

## Reconciliation Policy

### Rule 1: Local Storage is Source of Truth for Read State
- Mock API resets on app restart (in-memory only)
- Local storage (SharedPreferences) is the durable record
- On fetch: Merge local read flags INTO remote data (local wins for read state)

### Rule 2: Write Path Updates Both
- Successful `markAsRead`: Update mock API + persist to local
- Successful `markAllAsRead`: Update mock API + persist all IDs to local
- Failed write: Rollback UI, do NOT persist failed changes

### Rule 3: Reconciliation on Fetch
- Fetch remote notices
- For each notice: If local flag says read → mark as read regardless of API state
- If local says unread but API says read → trust API (server may have marked via other device)
- Recalculate unread count after reconciliation

### Rule 4: Stale API Protection
- Track last successful fetch timestamp (future enhancement)
- If API response older than last local write, prefer local state

## Data Structures

### SharedPreferences Key
- Key: `notice_read_flags`
- Value: JSON string of `Map<String, bool>` (noticeId → isRead)

### Notice State
```dart
enum NoticeFilter { all, unread, exams, classes, general }

@freezed
sealed class NoticeState with _$NoticeState {
  const factory NoticeState.loading() = NoticeLoading;
  const factory NoticeState.data({
    required List<Notice> notices,
    required int unreadCount,
    required NoticeFilter filter,
    required Set<String> expandedIds,
  }) = NoticeData;
  const factory NoticeState.empty({required NoticeFilter filter}) = NoticeEmpty;
  const factory NoticeState.error({
    required NoticeFailure failure,
    required NoticeFilter filter,
    required Set<String> expandedIds,
    String? snackbarMessage,
    String? retryAction,
  }) = NoticeError;
}
```

## Synchronization Flow

### Startup Flow
```
1. Initialize SharedPreferences
2. Read local read flags (localFlags)
3. MockNoticeApi.loadState(localFlags) → hydrates in-memory state
4. Repository.getNotices() 
   → remote.getNotices()
   → mockApi.syncWithLocal(localFlags)  // local wins for read
   → remote.getNotices() again (reconciled)
   → merge with local flags
   → return reconciled notices
5. Publish NoticeState.data with reconciled notices
6. Recalculate unreadCount
```

### Write Path (markAsRead)
```
1. Optimistic update: state = data with notice marked read
2. remote.markAsRead(id) → await API
3. On success: local.saveReadFlags(updatedFlags)
4. On failure: rollback to previousState, show error with retry
```

### Mark All Read
```
1. Optimistic update: all notices marked read
2. remote.markAllAsRead() → await API
3. On success: local.saveReadFlags(allIds: true)
4. On failure: rollback, show error with retry
```

## Synchronization Rules

### Reconciliation Policy
| Scenario | Action |
|----------|--------|
| Local says read, API says unread | Trust local (mark as read) |
| Local says unread, API says read | Trust API (mark as read) |
| Both agree | Use agreed state |
| Both unread | Keep unread |

### Conflict Resolution
- **Local wins for read**: If user marked read locally, keep it read
- **Server wins for unread→read**: If server marked read, sync to local
- **Failed writes**: Rollback UI, don't persist failed state

### Failure Handling
- Individual mark read failure: rollback single notice, show snackbar with retry
- Mark all read failure: rollback all, show snackbar with retry
- Network errors: show friendly error, offer retry

## Test Scenarios

| Scenario | Expected Behavior |
|----------|-------------------|
| Read one notice, restart | Notice remains read |
| Read multiple, restart | All marked read persist |
| Mark all read, restart | All remain read |
| Failed save | Rollback UI, no local persistence, snackbar with retry |
| Missing local data | Graceful empty state, no crash |
| Startup reconciliation | Local read flags override server unread |

## File Structure

```
lib/
├── features/notices/
│   ├── data/
│   │   ├── datasources/
│   │   │   ├── notice_local_data_source.dart
│   │   │   ├── mock_notice_api.dart
│   │   │   └── notice_remote_data_source.dart
│   │   └── repositories/
│   │       └── notice_repository_impl.dart
│   └── presentation/
│       ├── providers/
│       │   ├── notice_notifier.dart
│       │   ├── notice_state.dart
│       │   └── manual_providers.dart
│       └── widgets/
│           ├── notice_snackbar.dart
│           └── notice_list.dart
└── test/
    └── notice_persistence_test.dart
```

## Key Implementation Points

### Local Data Source
- Key: `notice_read_flags`
- JSON encoding/decoding with error handling
- Returns empty map on parse failure

### Mock API
- `loadState(localFlags)`: Hydrates in-memory state from local
- `syncWithLocal(localFlags)`: Merges local read flags (local wins for read)
- `loadState()`: Loads from assets on first init

### Repository
- `initialize()`: Loads local flags, calls `mockApi.loadState()`
- `getNotices()`: Calls `mockApi.syncWithLocal()`, then fetches reconciled data
- `markAsRead()`: Updates remote, then persists to local
- `markAllAsRead()`: Updates all remote, persists all to local

### Notifier
- `initialize()`: Calls repository.initialize(), then loadNotices()
- `markAsRead()`: Optimistic update, rollback on failure
- `markAllAsRead()`: Optimistic batch update, rollback on failure
- Retry mechanisms with operation tokens

### Error State
- `NoticeState.error` includes `snackbarMessage` and `retryAction`
- UI shows snackbar with retry action on error

## Testing Strategy

### Unit Tests
- `test/notice_persistence_test.dart`
  - Read one notice + restart
  - Read multiple, restart
  - Mark all read + restart
  - Failed save + rollback
  - Missing local data
  - Startup reconciliation

### Integration Tests
- Mark read → hot restart → verify persists
- Mark all → restart → verify all read
- Failure simulation → verify rollback + snackbar
- Missing local data → verify graceful handling

## Localization Keys

```json
// en.json
{
  "couldNotMarkRead": "Couldn't mark as read",
  "couldNotMarkAllRead": "Couldn't mark all as read",
  "retryMarkRead": "Retry",
  "retryMarkAllRead": "Retry"
}

// bn.json
{
  "couldNotMarkRead": "পড়া চিহ্নিত করতে ব্যর্থ",
  "couldNotMarkAllRead": "সব পড়া চিহ্নিত করতে ব্যর্থ",
  "retryMarkRead": "আবার চেষ্টা করুন",
  "retryMarkAllRead": "আবার চেষ্টা করুন"
}
```

## Configuration

### SharedPreferences Key
- Key: `notice_read_flags`
- Format: `{"noticeId": true/false}`

### Mock API Configuration
- Normal delay: 500ms
- Demo delay: 5 seconds (for skeleton visibility)
- Failure switches: `failNextLoad`, `failNextIndividualSave`, `failNextReadAllSave`

## Dependencies
- `shared_preferences`: Local storage
- `dio`: HTTP client (for mock adapter)
- `riverpod`: State management
- `freezed`: Immutable state
- `easy_localization`: Localization
- `mocktail`: Test mocking