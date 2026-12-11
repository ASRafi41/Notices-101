# Development Plan — Notice 101

All items are **planned**, not completed. Order follows dependency chain.

## Phase 1 — Setup & Scaffold (planned)

- [ ] Init git repo, `.gitignore`
- [ ] Create `README.md`, `docs/*`
- [ ] Install `flutter pub get`
- [ ] Wire `flutter_riverpod` (codegen) + `go_router` + `dio`
- [ ] Configure `easy_localization` (en + bn)

## Phase 2 — Data Layer (planned)

- [ ] Mock JSON data with 12 notices (en + bn, category, time, read flag)
- [ ] Mock API adapter: `GET /notices`, `GET /notices?filter=unread`, `POST /notices/{id}/read`, `POST /notices/read-all`
- [ ] Debug switch: fail next load or save once
- [ ] 5s delay on `GET /notices`
- [ ] `shared_preferences` local storage for read-state persistence
- [ ] `freezed` + `json_serializable` models (`Notice`, `NoticeCategory`)

## Phase 3 — Domain/Repository (planned)

- [ ] Repository interface (`NoticeRepository`)
- [ ] Repository implementation backed by mock API
- [ ] Riverpod notifiers for `notices` state, `isLoading`, `error`
- [ ] Optimistic mark-read (single + batch)
- [ ] Rollback logic on save failure
- [ ] Pull-to-refresh support

## Phase 4 — Presentation (planned)

- [ ] Notice list page with All / Unread chips + unread count badge
- [ ] Skeleton loading state
- [ ] Empty state ("You're all caught up" for unread filter)
- [ ] Error state with Retry
- [ ] Notice card: title + time + unread indicator (colour not sole cue)
- [ ] Tap → expand in place, full text, mark read instantly
- [ ] Mark all read button
- [ ] Category filter chips (bonus)
- [ ] Swipe to mark read/unread with undo (bonus)
- [ ] Attachment chip (bonus)

## Phase 5 — Polish & Verification (planned)

- [ ] `flutter analyze` clean
- [ ] `dart format .`
- [ ] Light + dark theme with suggested palette
- [ ] Verify all three states (loading, empty, error)
- [ ] Verify optimistic update + rollback with debug switch
- [ ] Verify read state survives restart (local storage)
- [ ] 30-second screen recording + screenshots

## Phase 6 — Delivery (planned)

- [ ] Git repo with ≥ 3 meaningful commits
- [ ] README: run, key decisions, cuts, more-time plans
- [ ] AI usage log
- [ ] Push to private `notice-101` repo on `feature/notice-101`
