# Structure and module map

Reference for agents and developers, moved out of `CLAUDE.md` on 2026-12-22. The rules are in [`AGENTS.md`](../../AGENTS.md); this file has the detail and the reasons.

## Structure

Monorepo: the Android app (`app/`) plus a sibling backend service (`backend/`), sharing one API
contract.

```
never-late/
├─ settings.gradle.kts          # Modules + repositories (Android app)
├─ build.gradle.kts             # Root: declares plugins (apply false)
├─ gradle.properties            # Gradle/AndroidX flags
├─ gradle/
│  ├─ libs.versions.toml        # Version catalog (single source of truth for versions)
│  └─ wrapper/                  # Gradle wrapper (pins Gradle 9.5.0)
├─ gradlew / gradlew.bat        # Wrapper launchers — always build via these
├─ app/
│  ├─ build.gradle.kts          # Android app module config + dependencies
│  └─ src/
│     ├─ main/
│     │  ├─ AndroidManifest.xml
│     │  ├─ java/com/neverlate/
│     │  │  ├─ MainActivity.kt        # Single Activity, hosts the Compose UI
│     │  │  ├─ NeverLateApplication.kt # @HiltAndroidApp — Hilt's root component
│     │  │  ├─ di/                    # Hilt modules — see the module map below
│     │  │  └─ ui/theme/              # Compose theme: Color / Theme / Type
│     │  └─ res/                      # strings, themes, launcher icon
│     ├─ test/                        # Local JVM unit tests
│     └─ androidTest/                 # Instrumented / Compose UI tests
├─ backend/                     # Kotlin + Ktor + Postgres service — its own Gradle build
│  ├─ build.gradle.kts          # Backend module config + dependencies (separate from the app)
│  ├─ docker-compose.yml        # Backend + Postgres for local dev
│  ├─ README.md                 # Run + smoke instructions (does NOT re-list endpoints; see contract)
│  └─ src/                      # Ktor app: auth (JWT), tasks REST, persistence
├─ tutorial/                    # Spanish lessons — OPTIONAL track (see Tutorial Track below)
└─ docs/
   ├─ api/                      # API contract — source of truth for client + server
   ├─ arquitectura.md           # Architecture decision log, feature by feature (the "why")
   ├─ mockups/                  # Master visual mockup + slice tracking table
   ├─ specs/                    # Feature specs (project-manager-docs)
   ├─ prompts/                  # Ready-to-paste session starters — one per feature, shipped and pending
   ├─ conceptos-pendientes.md   # Tutorial-track backlog (learning concepts), NOT the product roadmap
   ├─ ideillas.md               # Product ideas from the user, each turned into a prompt
   ├─ diferidos.md              # Backlog of work this project's own specs deferred (Out of Scope / Risks)
   └─ articles-api/             # Article catalog content (now the backend seed source)
```

### Current module map (`app/src/main/java/com/neverlate/`)

What each package holds **today**. For *why* it looks like this — the decision behind each piece —
see [`docs/arquitectura.md`](docs/arquitectura.md).

| Package | Contents |
|---|---|
| `di/` | Hilt modules: `DatabaseModule`, `NetworkModule`, `StorageModule`, `RepositoryModule` + `Qualifiers.kt`, plus `WidgetEntryPoint.kt` (`@EntryPoint`, resolved via `EntryPointAccessors.fromApplication` from `PendingTasksWidget.provideGlance` — the escape hatch for a `GlanceAppWidget`, which Hilt never constructs and so can never carry `@Inject`; exposes the `@ReminderRepo` layer specifically, so a future write from the widget can't reenter `TaskSurfacesRefreshingRepository.refreshSurfaces()`). `RepositoryModule` assembles the four-layer `TaskRepository` decorator chain — order matters: `TaskSurfacesRefreshingRepository` (unqualified, what the app injects) → `ReminderSchedulingRepository` → `OutboxTaskRepository` → `RoomTaskRepository`. |
| `domain/tasks/` | Pure, JVM-testable rules shared across surfaces: `pendingRowsFor`, `ReminderPlanning.kt` (reminder scheduling), `urgencyLevelFor` (countdown urgency), `deadlineProgressFor` (progress-bar fraction), `TaskListShaping.kt` (`filteredBy`/`sortedBy`/`groupedByUrgency`/`shapedBy`), `TaskStats.kt` (`weeklyStatsFor` → `WeeklyTaskStats`), `RemainingTime.kt` (`remainingTimeFor` — text-free classifier for the compact countdown, rendered by `ui/components/RemainingTimeLabel.kt`), `ColorRole.kt` (the single shared urgency/priority → color-*role* mapping — `urgencyColorRole`/`priorityColorRole` — consumed by thin per-world resolvers in Compose and Glance; see the `ui/widget/` row). |
| `domain/sync/` | Pure reconciliation logic for the sync engine (last-write-wins by `updatedAt`, delete wins over edit). JVM-testable, no Android deps. |
| `data/tasks/` | Room entities/DAOs for `Task` (incl. `completedAt`, `priority` enum via `@TypeConverter`, sync metadata `serverId`/`updatedAt`/`syncState`/`deleted`), the `task_outbox`, and `TaskTiming.kt` (locale-aware formatting). |
| `data/articles/` | Retrofit `ArticlesApi` + `ArticleDto` (wire shape, mapped by `toDomain()`), Room `ArticleEntity`/`ArticleDao`, `article_remote_keys`, `ArticlesRemoteMediator` (Paging 3), `CachingArticleRepository` (Room = single source of truth). |
| `data/auth/`, `data/sync/` | `EncryptedTokenStorage` (Keystore-backed, access + refresh token), `AuthInterceptor` (Bearer), `TokenAuthenticator` (single-flight `401` refresh), `SyncEngine` (push outbox / pull `?since=`), `AuthRepositoryImpl`. |
| `ui/navigation/` | `AppNavHost` (auth gate: `Guest`/`LoggedIn` are **separate `when` arms** — do not merge them, guest adoption depends on the recomposition) and `MainAppNavHost` (bottom `NavigationBar` on compact, `NavigationRail` on medium/expanded, both over one shared `MainNavGraph`). |
| `ui/tasks/`, `ui/articles/`, `ui/settings/`, `ui/stats/` | The screens. Tasks/Articles/Settings are peer top-level destinations; Article Detail, Task Edit, Stats and Login/Register are secondary routes (no bottom bar). `ArticlesListDetailPane` gives Articles a two-pane layout at expanded width. |
| `ui/components/` | Shared UI building blocks: `MessageState` (empty/error/loading state used by Tasks, Articles, Stats), `ReadableWidthContainer` (max-640dp centered constraint on large windows), `RemainingTimeLabel.kt` (`formatRemainingLabel(Context, Long)` — the single home of compact remaining-time text, called by the task card, widget and notification). |
| `ui/notification/` | Lock-screen notification + foreground service, plus the reminder scheduler, `ReminderReceiver`, `BootReceiver`/`BootRescheduleWorker`. Two notification channels: silent `tasks_pending`, alerting `task_reminders`. Two alarm kinds share that alerting channel — `ReminderKind.LEAD_TIME` (feature 09, N minutes before a deadline) and `ReminderKind.TIME_UP` (times-up-alert feature, fires the instant a task's `timerEndsAt`/`deadline` actually runs out, `min` of the two when both apply) — namespaced by `requestCodeFor(taskId, kind)` and a distinct `Intent.action` so the two alarms can never collide (see `docs/arquitectura.md`'s D1). `BootRescheduleWorker` is also enqueued from `NeverLateApplication.onCreate` (cold start), not just after `BOOT_COMPLETED`. On API 26+ the alerting `task_reminders` channel is created with `setBypassDnd(true)` (focus-mode-shielding, guarded by `isNotificationPolicyAccessGranted()`) so it can survive a Modo Foco session's Do Not Disturb — see the `ui/focus/` row below. |
| `ui/focus/` | Modo Foco: `FocusScreen`/`FocusViewModel` (the full-screen session + exit ritual, núcleo spec) plus its **device shield** (focus-mode-shielding spec) — three optional, independent measures chosen in the entry dialog (`TasksScreen.kt`'s `FocusEntryDialog`). `domain/focus/FocusShieldRestore.kt` holds the pure pieces: `FocusShieldOptions` (the three booleans, D11 defaults) and `shieldRestoreActionFor` (the six-row Do-Not-Disturb restoration decision, D5 — the only measure with a receipt, see `docs/arquitectura.md`'s D1/D4). `FocusShieldController`/`AndroidFocusShieldController` wrap the platform `NotificationManager` (`applyDoNotDisturb`/`restore`/`cancelBackstop`, injected via `di/StorageModule.kt`) behind the `ACCESS_NOTIFICATION_POLICY` **special access** declared in the manifest (never a runtime-permission dialog — checked via `isNotificationPolicyAccessGranted()`, offered via `SpecialAccessNotice` below, and never required: a denied/revoked grant simply means the measure is not applied, no crash, no blocked flow); `applyFocusShieldOnSessionStart` is the write-ahead start sequence, called from `AppNavHost.kt`'s `onFocusClick` right alongside the Activity-scoped `startLockTask()` attempt (screen pinning, D7 — friction, not a lock, verified via `getLockTaskModeState()` read back, never a receipt). `FocusShieldRestoreWorker` is the 12h `WorkManager` backstop **and** the immediate cold-start check enqueued from `NeverLateApplication.onCreate`; `MainActivity.onCreate` separately releases stray pinning on a cold start with no active session. Immersive system bars + `FLAG_KEEP_SCREEN_ON` are a `DisposableEffect` inside `FocusRoute` (never `MainActivity`, which stays limited to `enableEdgeToEdge()`) — composable-scoped, no undo machinery needed. `ui/components/SpecialAccessNotice.kt` (the shared *check → explain → send to Settings* special-access idiom, re-checked on `ON_RESUME`) is used by both this feature's Do-Not-Disturb row and `SettingsScreen`'s exact-alarm notice. |
| `ui/widget/` | Home-screen widget (Glance). Gets its `TaskRepository` from Hilt via `di/WidgetEntryPoint.kt` (`PendingTasksWidget.provideGlance` no longer hand-builds `NeverLateDatabase`/`RoomTaskRepository`). Colors come from the app's own schemes via `glance-material3`'s `ColorProviders` bridge, **not** from `MaterialTheme` — a Glance composition has no access to it. The urgency/priority → color **mapping** lives once in `domain/tasks/ColorRole.kt`; `WidgetColors.kt`'s `urgencyColorProvider` / `Priority.glanceIndicatorColor()` are thin resolvers over that shared role token (their Compose counterparts, `colorForUrgency` / `Priority.indicatorColor()`, resolve the same roles against `MaterialTheme`/`NeverLateExtras`) plus hand-written `ColorProvider(day, night)` pairs for the roles the bridge doesn't carry: `calm`/`soon` and `outlineVariant`. Rounded corners come from a shape drawable + `ColorFilter.tint`, never `GlanceModifier.cornerRadius` (API 31+ vs `minSdk` 24). |
| `ui/theme/` | `Color`/`Theme`/`Type` — Material 3 tokens plus `NeverLateExtras` (urgency colors). `LightColorScheme`/`DarkColorScheme` are `internal` (not `private`) because the widget is a second consumer. Theme preference (light/dark/system) is persisted in the shared `user_prefs` DataStore. |

Persistence at a glance: **`NeverLateDatabase` is at version 6**, `exportSchema = true`, schemas
committed under `app/schemas/`. Migrations from v3 onward are **additive and tested**
(`MigrationTestHelper`) — never destructive, because guest-mode tasks live only on-device.
User preferences (theme, reminders on/off + lead time, onboarding) live in the `user_prefs`
DataStore; **tokens never do** — they live in the Keystore-backed encrypted store.

Security note that outlives its feature: the local dev backend is plaintext HTTP, allowed only by a
**debug-build-only** network security config (`app/src/debug/res/xml/network_security_config.xml`)
scoped to `10.0.2.2`/`localhost`. **Before any real deployment the backend must be served over
HTTPS**; never widen this exception or copy it into the release manifest.
