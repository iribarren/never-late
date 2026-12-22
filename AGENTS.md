# Never Late Again: contributor and agent guide

A native Android app (Kotlin, Jetpack Compose) that helps people with ADD/ADHD manage their time and their tasks. It is an offline-first client of a small Kotlin/Ktor + Postgres backend (`backend/`). An account is optional: a guest's tasks live only on the device until they sign in.

**The product comes first:** correct, secure, accessible, localized and maintainable. This file is the source of the repository rules for every coding agent; `CLAUDE.md` imports it and adds what only Claude Code needs.

## Tier: free with ads

The app will be free, show ads, and sell a way to remove them. None of that is built yet.

- **Any revenue is commercial use.** Before the first ad, the terms of every third-party source, API, font, image and data set allow it, recorded in `docs/third-party.md` with the date. Check the terms before the code.
- **Release blockers, each its own spec'd feature:** a privacy policy, a consent flow that runs before any ad or tracking SDK loads, the store's data-safety form, account and data deletion, a signed release build with code shrinking, and CI. Do not improvise one inside an unrelated change.
- **High-risk code:** the ads SDK, consent, billing, authentication and tokens, sync, Room migrations, and the manifest (permissions, exported components). A change there is reviewed before its pull request (see "Reviews"). A new permission or SDK needs the user's agreement first.
- No ad or analytics SDK starts before consent. No personal data, token or task text in logs.
- Signing keys, store credentials and ad-network keys never enter the repository.
- **The repository is public.** The user reviews that when billing or ads are added: raise it before the first commit that adds either.
- A release follows the `release-readiness` skill. The user signs, uploads and publishes.

## Commands

```sh
./gradlew :app:assembleDebug
./gradlew :app:testDebugUnitTest --tests "com.neverlate.domain.tasks.TaskListShapingTest"   # scoped, while iterating
sh scripts/gate.sh                          # the gate: the unit tests pass and androidTest compiles
cd backend && docker compose up --build     # backend and Postgres; the emulator reaches it at http://10.0.2.2:8080
```

- **JDK: the system one.** Never set `JAVA_HOME` or `org.gradle.java.home`.
- Always `./gradlew`, never a system `gradle`. Versions live only in `gradle/libs.versions.toml`.
- **Installing on, launching or driving an emulator or a device is the user's job,** in every workflow. Verify at the code level: compile, tests, and the diff against the spec.
- Run everything inside the project tree, never in a scratch folder. If something can't run in place, stop and report the blocker with a proposed fix.
- Setup, the toolchain versions and testing on a physical device: `docs/agents/development.md`.

## Rules

- **Room is the local source of truth; the backend is the authority for synced data.** Every screen reads from Room and works offline. Mutations go through the outbox, and the sync engine reconciles them.
- **The client is untrusted.** Ownership checks, validation and authority over `id` and `updatedAt` live on the server.
- **The contract comes first.** `docs/api/contract.md` is the single source of truth for the HTTP API. A change to a request or response shape, a status code or auth changes the contract in the same change, then client and server follow. No other file lists endpoints.
- **Migrations are additive and tested.** `NeverLateDatabase` is at version 6, with schemas exported to `app/schemas/`. A schema change bumps the version, ships a hand-written `Migration`, commits `app/schemas/N.json` and proves data survival with a `MigrationTestHelper` test. Never a destructive fallback: a guest's tasks exist only on the device.
- **Secrets:** none in tracked files. Tokens live in the Keystore-backed encrypted store, never in DataStore. Backend secrets come from environment variables. `local.properties` is ignored: a personal address goes there, never in a tracked file.
- **Cleartext HTTP is debug-only**, scoped to `10.0.2.2` and `localhost` in `app/src/debug/res/xml/network_security_config.xml`. Never widen it, never copy it into the release manifest, never commit a LAN address there.
- UI is Jetpack Compose with Material 3, no XML layouts. Screen state is a `ViewModel` with a `StateFlow`; composables stay stateless where they can.
- Every screen covers loading, empty and error with `ui/components/MessageState`.
- All user-facing text is in `strings.xml`: Spanish is the base and `values-en` the English variant, kept in sync. Counts use `<plurals>`; dates and numbers follow the `Locale`.
- Touch targets are at least 48dp, a `contentDescription` means something, and layouts reflow at the largest font scale.
- Reuse the theme tokens (`ui/theme/`, `NeverLateExtras`) and the existing components. No one-off styling.
- Code, comments, identifiers and resource ids are in English. Tutorial lessons are in Spanish.
- Keep the code exemplary: clear names, small functions, and a comment where a concept that is not obvious first appears.

## Workflow

A new feature follows these steps, in order. `docs/agents/workflow.md` has the full text and the reasons.

1. **Ask about the tutorial** before the spec: yes, no, or decide at the end (`docs/agents/tutorial-track.md`).
2. **Spec first:** `docs/specs/YYYY-MM-DD-feature-name.md`, with Overview, User Stories, Acceptance Criteria, Visual & UX Design, Out of Scope, Dependencies, Risks and the `Tutorial:` field.
3. **The user approves the spec:** behaviour, look and the tutorial decision. An approval, and every open either/or choice, is asked as a choice of options, never buried in prose.
4. **Branch** `feature/<short-name>` from `master`.
5. **One writer implements and tests.** Never split code and tests between two agents. The tasks and their evidence are tracked in `odd/tasks/<feature>.md`.
6. **Gate:** the orchestrator runs `sh scripts/gate.sh` once and reviews the diff.
7. **Design review:** check the visual acceptance criteria and update `docs/mockups/README.md` (`docs/agents/design.md`).
8. **The lesson,** only if the spec asked for one.
9. **Commit on the feature branch.**

- **A bug fix:** diagnose, branch `bugfix/<short-name>` from `master`, add a regression test that fails before the fix, fix, commit. No lesson unless the user asks.
- **Never commit on `master`.** Branch names are lowercase with hyphens. Enable the git hooks once per clone: `git config core.hooksPath .githooks`.
- **Commit messages: two lines at most.** What changed and, briefly, why. No file lists.
- Pushing, opening a pull request and merging are the user's decisions.
- **Docs change in the same branch as the behaviour.** The `doc-check` skill lists which.

## Build and test execution

Each rule exists because its absence produced a stuck run (`docs/agents/workflow.md`).

- **One actor touches the tree at a time.** The orchestrator runs no Gradle and no Git while a subagent is live, and the reverse.
- **Foreground, with an explicit `timeout`.** Never poll and never wait in a loop: background work notifies when it ends.
- **The full suite runs once,** by the orchestrator, as the gate. A subagent runs only scoped tests (`--tests`) or `:app:compileDebugAndroidTestKotlin`.
- **A timeout is a blocker, not a retry.** Report it and stop.

## Reviews

Receipt-driven review mode is off. Each work-unit commit is assessed with `gentle-ai review assess --base-ref <last reviewed boundary> --committed-only`.

- A review is due when the assessment flags a high-risk commit (see "Tier"), or when a code range passes about 400 lines.
- Never the whole branch, and never a docs-only change.
- `CLAUDE.md` has the procedure for Claude Code.

## Definition of done

- **The gate is green.** Pure logic in `domain/` has JVM tests. What only a device can prove has an instrumented test, which compiles in the gate and which the user runs.
- Migrations are additive and tested.
- The contract was updated first.
- Security holds: no secrets in tracked files, cleartext stays debug-only, validation and ownership on the server.
- Accessibility and both languages hold.
- Every state is designed: loading, empty and error.
- The visual acceptance criteria pass, and `docs/mockups/README.md` says what shipped.
- The docs match reality.

## Map

| Read | When |
|---|---|
| `docs/agents/structure.md` | The folder tree, and what each package holds |
| `docs/arquitectura.md` | Why the code looks the way it does, feature by feature |
| `docs/api/contract.md` | Any change that crosses the app and the backend |
| `docs/agents/development.md` | Setup, toolchain versions, the backend, a physical device |
| `docs/agents/workflow.md` | The full workflow, the build rules and the documentation checklist |
| `docs/agents/design.md`, `docs/mockups/` | Any change a person sees |
| `docs/agents/tutorial-track.md`, `tutorial/` | A feature that carries a lesson |
| `docs/specs/`, `docs/prompts/` | The specs, and the session starter of each feature |
| `docs/ideillas.md`, `docs/diferidos.md`, `docs/conceptos-pendientes.md` | Backlogs: ideas, deferred work, tutorial slots. None is a commitment |
| `backend/README.md` | Running and smoke-testing the backend |
