# Workflow, build rules and documentation checklist

Reference for agents and developers, moved out of `CLAUDE.md` on 2026-12-22. The rules are in [`AGENTS.md`](../../AGENTS.md); this file has the detail and the reasons.

Cross-references to other sections now point to files in this folder: **Tutorial Track** is `tutorial-track.md`, **Design in the Workflow** is `design.md`, **Structure** is `structure.md` and **Development** is `development.md`.

## Definition of Done

The product bar. A feature is done when **all** of these hold — this list replaced the tutorial
lesson as the criterion for "finished".

- **Tests pass, and `androidTest/` compiles.** Pure logic (`domain/`) has JVM unit tests; UI/DB
  behaviour that can only be proven on a device has an instrumented test.
  `timeout 600 ./gradlew :app:testDebugUnitTest :app:compileDebugAndroidTestKotlin --console=plain`
  is green before committing — run once, by the orchestrator (see **Build & test execution**).
  Compiling `androidTest/` is cheap (no device needed) and is part of the gate precisely because
  `testDebugUnitTest` alone never touches that source set — an instrumented test that stops
  compiling is otherwise indistinguishable from one that was never written (see
  `bugfix/instrumented-tests-drift`, 2026-08-18). *Running* the instrumented suite on a device still
  stays the user's job (see **Execution Policy**).
- **Migrations are additive and tested.** Any Room schema change bumps the version, ships a
  hand-written `Migration`, commits the exported `app/schemas/N.json`, and proves data survival with a
  `MigrationTestHelper` test. **Never** fall back to a destructive migration: guest-mode tasks exist
  only on-device and would be lost.
- **The contract is updated first.** Any change to request/response shapes, status codes or auth
  updates `docs/api/contract.md` in the same change, with client and server reconciled to it.
- **Security holds.** No secrets in tracked files (`local.properties` is git-ignored); the cleartext
  network exception stays **debug-only**; validation and ownership checks live on the server.
- **Accessibility and i18n hold.** Touch targets ≥ 48dp, meaningful `contentDescription`s, layout
  reflows at the largest font scale; all user-facing text in `strings.xml` with the Spanish base and
  the English `values-en` variant kept in sync (counts via `<plurals>`, dates/numbers per `Locale`).
- **Every state is designed.** Each screen covers loading, empty and error — reuse
  `ui/components/MessageState` instead of inventing per-screen states.
- **The visual ACs pass.** The spec's visual acceptance criteria are verified and
  `docs/mockups/README.md` reflects what shipped (see **Design in the Workflow**).
- **Docs match reality.** See **Documentation Update** below.

Known production gaps, each to be taken as its own spec'd feature — do not improvise them inside an
unrelated change: **CI** (there is no `.github/` yet: build + unit tests on every PR),
**signed release + versioning**, and **crash reporting / observability**.

## Execution Policy

- NEVER run anything in a scratch/temporary directory (e.g. `/tmp/...`), and NEVER execute
  commands, tests, installs, or tooling outside the project folder.
- All commands MUST run inside the project tree (the Gradle wrapper's own caches under
  `~/.gradle` and the Android SDK under `~/Android/Sdk` are the standard tooling locations and
  are allowed).
- If a constraint prevents running something in place (missing dependency, unsuitable image,
  missing SDK package), STOP. Report the blocker and propose fixes (install the SDK package via
  `sdkmanager`, adjust config, add the dependency) and wait for the user to decide.

## Mandatory Workflow

### New Feature Workflow

When the user requests a new feature or enhancement, ALWAYS follow this sequence:

1. **Ask about the tutorial**: Before anything else, ask the user via `AskUserQuestion` whether this
   feature carries a Spanish lesson (*sí / no / decidir al final*). See **Tutorial Track (optional)**.
2. **Specification first**: Delegate to the `project-manager-docs` agent to define the feature. The
   spec is saved in `docs/specs/YYYY-MM-DD-feature-name.md`. Must include: Overview, User Stories,
   Acceptance Criteria, **Visual & UX Design**, Out of Scope, Dependencies, Risks, and the
   **`Tutorial:`** field carrying the answer from step 1. See **Design in the Workflow** below for
   what the Visual & UX Design section must contain.
3. **User approval**: Present the spec. Do NOT proceed until the user explicitly approves — approval
   covers **behaviour, look and the tutorial decision** (all three are part of what is signed off).
4. **Create feature branch**: `feature/<short-name>` from `master`.
5. **Implement and test**: Delegate to the `android-engineer` agent — **one** agent writes the app
   code, writes its tests and runs them scoped. Do not split implementation and tests across two
   agents: the handoff costs a full cold context and puts two actors on the same working tree.
   Implement to the spec's **visual acceptance criteria**, not just its behavioural ones.
6. **Gate**: Once the agent has handed back, the orchestrator runs the full suite **once**
   (see **Build & test execution** below) and reviews the diff. That review is what replaces the
   second pair of eyes the old two-agent split provided — do not skip it. Meet the
   **Definition of Done**.
7. **Design review**: Verify the built UI against the feature's **visual acceptance criteria** and
   its slice of the master mockup, and update the mockup tracking (`docs/mockups/README.md`) to mark
   what this feature delivered vs. what stays pending. See **Design in the Workflow** below.
8. **Tutorial lesson — only if the spec says so**: if the spec's `Tutorial:` field asked for one (or
   was *decidir al final* and the user now says yes), add the Spanish `tutorial/NN-*.md` before
   committing. Otherwise skip this step entirely.
9. **Commit on the feature branch**: Never directly on `master`.

### Build & test execution (who runs what)

Binding for the orchestrator and for every subagent. These are not style preferences: each rule
here exists because its absence produced a stuck run.

- **One actor touches the tree at a time.** The orchestrator does not invoke Gradle or Git while a
  subagent is live, and vice versa. `.gradle/*.lock` and `app/build/test-results/` are shared
  resources — two concurrent invocations either block on the lock (which looks exactly like a hang)
  or overwrite each other's results and produce failures that are not real.
- **Never poll.** Background work notifies on completion by itself. No `jobs`, no repeated
  `BashOutput` checks, no turn whose only content is "still waiting".
- **Foreground, with an explicit `timeout N`.** That timeout is the only thing bounding a hang from
  the outside. There is no reason to background a test run: the full unit suite takes **~15 s** warm
  and the scoped runs are faster still, all far inside the tool's 10-minute foreground limit. If a
  command ever does exceed that ceiling, launch it in the background **once** and let its completion
  notification end the wait — never a poll, and never a second copy of the same command.
- **One JDK, one daemon.** Invoke Gradle with no `JAVA_HOME=` prefix and no `org.gradle.java.home`:
  the system JDK is the only one either build needs. Pointing Gradle at a different JDK on some
  invocations makes it treat the running daemon as incompatible and fork a fresh 2 GB one, throwing
  away every warm cache.
- **The full suite runs exactly once**, by the orchestrator, as the gate before committing. It also
  compiles (never runs) the instrumented source set, so a signature drift between `androidTest/` and
  the screens it exercises can't silently disappear from coverage the way it did before
  `bugfix/instrumented-tests-drift`:

  ```bash
  timeout 600 ./gradlew :app:testDebugUnitTest :app:compileDebugAndroidTestKotlin --console=plain
  ```

  Subagents only ever run scoped, foreground runs filtered with `--tests` (or, for a compile-only
  check, `:app:compileDebugAndroidTestKotlin` on its own). Gradle itself will now kill any single test
  task that runs longer than ten minutes (`app/build.gradle.kts`), so a hang fails the build instead
  of stalling the session.
- **A timeout is a blocker, not a retry.** If a command hits its `timeout`, report it and stop —
  see **Execution Policy** above. Relaunching it blindly is how a session burns an hour.

> **`android-engineer` replaced the old pair.** Specs and session starters written before this
> change (most of `docs/specs/` and `docs/prompts/`) end with an `Agentes:` line naming
> `mobile-engineer` for the code and `qa-engineer` for the tests. Those two agents no longer exist —
> read every such line as **`android-engineer` for both**. Those historical lines are left untouched
> on purpose: they record how a shipped feature was built, not what to do today. `/test` routes to
> `android-engineer` as well, as a deliberate test-only pass.

### Bug Fix Workflow

When the user reports a bug:

1. **Diagnose**: Understand the bug.
2. **Create bugfix branch**: `bugfix/<short-name>` from `master`.
3. **Fix and test**. Add a regression test that fails before the fix.
4. **Commit on the bugfix branch**.

Bug fixes carry **no tutorial lesson** by default and the question is not asked — write one only if
the user explicitly asks (as happened once with `tutorial/12b-keystore-recuperacion.md`).

### Branch Rules

- NEVER commit directly to `master`.
- Branch naming: `feature/<name>` or `bugfix/<name>`, lowercase, hyphen-separated.
- If already on a feature/bugfix branch, continue on it.

> Note: the `check-branch.sh` hook enforces this by blocking source edits on the main branch.
> `MAIN_BRANCHES` in that hook already includes `master`.

### Commit Messages

- **Max two lines.** State what feature/fix was added and, briefly, why — no bullet lists, no
  file-by-file breakdown, no restating the diff.
- Skip narrating implementation detail (which classes, which files) — that's what `git show` is for.

### Documentation Update (mandatory before committing)

Every PR that changes observable behaviour MUST update the relevant documentation in the same
branch. Check each item that applies (run `/doc-check` to audit this against your diff):

- **Request/response shape, status code or auth changed?** → `docs/api/contract.md`, with client and
  server reconciled to it.
- **Visible UI change?** → Update the mockup tracking (`docs/mockups/README.md`): mark the slice this
  feature delivered and anything still pending (see **Design in the Workflow**).
- **New dependency?** → Add it to the version catalog `gradle/libs.versions.toml` — never a hardcoded
  version in a `build.gradle.kts`.
- **New permission / manifest change?** → Reflect it in `docs/agents/structure.md`.
- **Room schema changed?** → Version bumped, additive migration + exported `app/schemas/N.json` +
  `MigrationTestHelper` test (see **Definition of Done**).
- **Setup/commands/SDK/versions changed?** → Update `docs/agents/development.md`, and the Commands block of `AGENTS.md`.
- **New sub-project/module or architectural decision worth remembering?** → `docs/agents/structure.md`,
  and add the decision to `docs/arquitectura.md`.
- **Did the spec ask for a tutorial lesson?** → Add `tutorial/NN-*.md` and flip its status in
  `tutorial/README.md` + `docs/conceptos-pendientes.md`. **If the spec said no, skip this — it is not
  a missing item.**
