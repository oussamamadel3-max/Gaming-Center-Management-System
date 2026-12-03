# Feature Architecture — Gaming Center Mobile

> **Approved 2026-12-03.** Every Gaming Center screen after `TASK-018` is built
> as a feature module on top of `app_core` (`lib/core/`). Do not put product
> logic inside `lib/core/`.

## Layout

```text
lib/
├── core/                 # app_core — reusable; avoid Gaming-specific edits
├── config/               # host wiring: API paths + navigation path constants
├── app/                  # GoRouter composition / placeholders during bootstrap
└── features/
    ├── auth/             # TASK-019
    ├── devices/          # TASK-020
    ├── sessions/         # TASK-021
    ├── sales/            # TASK-022
    ├── purchases/        # TASK-023
    ├── expenses/         # TASK-024
    ├── ledger/           # TASK-025
    ├── reports/          # TASK-026
    └── dashboard/        # TASK-027
```

Each feature uses three layers:

| Layer | Responsibility | Typical contents |
|---|---|---|
| `data/` | Talk to the Backend via `app_core` networking | DTOs, remote data source, repository impl |
| `application/` | Orchestrate use cases | use cases / providers that call repositories |
| `presentation/` | UI + UI state | screens, widgets, Riverpod `Notifier`s |

**Dependency direction (strict):** `presentation` → `application` → `data`.  
Never import `presentation` from `application`/`data`, and never import `data` from `presentation` (go through `application`).

## What stays outside `features/`

| Path | Role |
|---|---|
| `lib/core/**` | Shared `app_core` (network, session, router guards, theme, errors) |
| `lib/config/gaming_center_endpoints.dart` | Real Backend REST paths (`GamingCenterEndpoints`) |
| `lib/config/gaming_routes.dart` | Feature navigation path constants (`GamingRoutes`) |
| `lib/app/gaming_feature_routes.dart` | `GoRoute` tree; builders point at feature screens as they land |
| `lib/main.dart` | `ProviderScope` + `AppCoreConfig` override |

## Conventions

1. Reuse `Result` / `Failure` / `ApiClient` / `ErrorDisplay` / `MyEmptyState` from `app_core`.
2. Call Backend paths only through `GamingCenterEndpoints` (or feature data helpers that wrap them).
3. Navigate with `GamingRoutes` / `AppRoutes` — do not hard-code path strings in screens.
4. Keep `roleAllows` unused (`BR-001`: single `CenterOwner` role).
5. Session timers must use `StartTimeUtc` + `ServerUtcNow` (`NFR-007`), never a local-only clock.
6. Money displays use `USD` / `$` with Western numerals (`NFR-012`).

## Task mapping

See `docs/DEVELOPMENT_TASKS.md` Group 7 (`TASK-019`–`TASK-027`).
