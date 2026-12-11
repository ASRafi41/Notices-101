# AI Usage Log — Notice 101

All AI prompts used during this project's development.

## Prompt 1 — Environment Inspection & Git Init

**Context**: Inspecting existing Flutter project, checking git, Flutter, Dart versions. No repo existed yet.

**Goal**: Determine starting state before any code/docs creation.

**Prompt**: `/prompt-00 — environment inspection and git setup` (the system prompt asking for Tasks 1-5).

**Outcome**: 
- Identified Flutter 3.35.4 + Dart 3.9.2 on Windows
- Found existing `pubspec.yaml` with dependencies: `flutter_riverpod`, `riverpod_annotation`, `go_router`, `dio`, `freezed_annotation`, `json_annotation`, `easy_localization`, `shared_preferences`
- No `.git` directory; existing `README.md` was minimal boilerplate
- `gh` CLI not installed
- Existing `.gitignore` present but incomplete
- `lib/main.dart` was default Flutter counter app

**Prompt**:
  Read tool to inspect `C:\Users\sulta\StudioProjects\notice_101`, check `flutter --version`, `dart --version`, `git --version`, `gh --version`, `git config --list`, `gh auth status`. Bash to list files, read existing .gitignore, README.md, lib/main.dart.

## Prompt 2 — README.md Creation

**Context**: Existing README was generic boilerplate; needed project-specific content per Assessment Brief.

**Goal**: Write README covering overview, features, stack, project structure, how to run, key decisions, what was cut, more-time plans, AI usage log.

**Prompt**: Write a comprehensive README.md that documents the Notice 101 app per the Assessment Brief requirements, including all must-have deliverables (README, docs/*, AI usage log, screenshots, 30s recording) and planning decisions.

**Outcome**: README.md created with full project overview, feature list, stack table, project structure diagram, how to run commands, key decisions table, what was cut/deferred, and AI usage log placeholder section.

## Prompt 3 — docs/architecture.md Creation

**Context**: Need to document the architecture decisions for the Flutter feature-first structure, data flow, state management choices, error handling, and extensibility.

**Goal**: Document architecture so future decisions are guided by documented rationale.

**Prompt**: Write `docs/architecture.md` covering: feature-first vs layer-first, data flow diagram, key packages and their roles, state management approach, error handling strategy, and extensibility notes for category filters, swipe actions, and attachment chips.

**Outcome**: `docs/architecture.md` created with full architecture overview.

## Prompt 4 — docs/development_plan.md Creation

**Context**: Need to plan all development phases as "planned, not completed" items with dependency order.

**Goal**: Break down work into phases with clear dependencies, making it easy to track progress.

**Prompt**: Write `docs/development_plan.md` with 6 phases: Setup & Scaffold, Data Layer, Domain/Repository, Presentation, Polish & Verification, and Delivery. Each phase has checkbox items planned but not completed.

**Outcome**: `docs/development_plan.md` created with 6 phases and items.

## Prompt 5 — docs/requirements_checklist.md Creation

**Context**: Need a detailed checklist of all must-have and bonus requirements from the Assessment Brief.

**Goal**: Capture every requirement so nothing is missed during development.

**Prompt**: Write `docs/requirements_checklist.md` covering all Must Have items (fetch mock API, filter chips, pull-to-refresh, states, optimistic updates, rollback, expand-in-place, local storage, Bangla/English, theme, light/dark, mock data only, flutter analyze clean, formatting, README, AI log, screenshots, recording) and Bonus items (category chips, swipe actions, attachment chip). Also include Mock API contract and stack/rules checklist.

**Outcome**: `docs/requirements_checklist.md` created with comprehensive checklist.

## Summary

Total prompts: 5
- Prompt 1: Environment inspection (git/Flutter/Dart status)
- Prompt 2: README.md creation
- Prompt 3: docs/architecture.md
- Prompt 4: docs/development_plan.md
- Prompt 5: docs/requirements_checklist.md

All prompts were used to initialize the project before any application code was written.