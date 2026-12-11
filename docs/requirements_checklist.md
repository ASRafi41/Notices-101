# Notice 101 Requirements Checklist

All items are **planned**, not completed. Order follows dependency chain.

## Must Have

- [ ] **Fetch notices** through a repository from mock API (local JSON with 5s delay)
- [ ] **Dio mock adapter** or plain fake class for HTTP communication
- [ ] **List with All / Unread filter chips** + unread count badge
- [ ] **Pull to refresh** functionality
- [ ] **Skeleton loading state** (visible during 5s delay)
- [ ] **Empty state** ("You're all caught up" for unread filter)
- [ ] **Error state** with Retry action
- [ ] **Optimistic mark-as-read** on open (card expands in place)
- [ ] **Optimistic Mark all read** functionality
- [ ] **Rollback on save failure**: item becomes unread + snackbar with Retry
- [ ] **No raw error messages** shown to user
- [ ] **Protect against double taps**
- [ ] **Tap notice → expand in place** to show full text
- [ ] **Read state survives app restart** via local storage
- [ ] **Bangla and English** via easy_localization (no hard-coded user text)
- [ ] **Light and dark themes** with consistent colors/spacing
- [ ] **Mock data only** (no real API keys)
- [ ] **≥ 3 meaningful git commits**
- [ ] **`flutter analyze` clean**
- [ ] **`dart format .`** for code formatting
- [ ] **README** with run steps, key decisions, cuts, more-time plans
- [ ] **AI usage log** in README
- [ ] **Screenshots** of every screen on one phone
- [ ] **30-second screen recording**

## Bonus (Optional)

- [ ] **Category filter chips** (filter by notice category)
- [ ] **Swipe to mark read/unread** with undo
- [ ] **Attachment chip** for notices with links

## Mock API Contract

| Call | Returns | Notes |
|------|---------|-------|
| `GET /notices` | 200 `{ server_time, notices: [...] }` | All notices |
| `GET /notices?filter=unread` | 200 same shape | Only `is_read: false` |
| `POST /notices/{id}/read` | 200 `{ id, is_read: true }` | Marks one as read |
| `POST /notices/read-all` | 200 `{ updated: <count> }` | Marks all as read |

- Keep read flags in memory inside mock API
- Save read flags in local storage for restart survival
- Debug switch: make next load or save fail once

## Stack & Rules

- [ ] Latest stable Flutter, Dart 3
- [ ] `flutter_riverpod` + `riverpod_annotation` (codegen)
- [ ] `go_router`
- [ ] `dio`
- [ ] `freezed`
- [ ] Folders: `features/<name>/{data,domain,presentation}`
- [ ] Screens never import data layer
- [ ] Bangla + English via `easy_localization`
- [ ] Colours/spacing from theme
- [ ] Light + dark mode
- [ ] Mock data only