# Agent configuration streamline

**Objective:** move never-late to the shared setup: `AGENTS.md` as the source of rules, the ads tier, skills in place of commands, and no dead configuration.

**Branch:** `chore/agent-config-streamline`, from `master`. Not pushed.

## Decisions (user, 2026-12-22)

- Tier: free with ads, with a paid option to remove them.
- Receipt-driven review mode stays off. Reviews: `gentle-ai review assess` per commit, `/code-review` when a commit is high-risk or a range passes about 400 lines.
- The repository stays public for now. The user reviews that when billing or ads are added.
- Other coding agents are used as well, so `AGENTS.md` is the source and `CLAUDE.md` imports it.

## Tasks

- [x] T1 `CLAUDE.md` (494 lines) became `AGENTS.md` (111 lines) plus `CLAUDE.md` (11 lines). The reference sections moved word for word to `docs/agents/`: `structure.md`, `development.md`, `workflow.md`, `tutorial-track.md`, `design.md`.
- [x] T2 The six commands became skills with the same names (`/feature`, `/spec`, `/bugfix`, `/test`, `/pr`, `/doc-check`). `/pr` runs only when the user types it.
- [x] T3 The four agents lost the memory instructions pasted into each (about 130 lines apiece): `memory: project` already supplies them.
- [x] T4 `.claude/settings.json`: 23 allow rules removed (they have no effect in bypass mode). The Stop hook `check-tests.sh` is gone: the gate and the workflow cover it. The edit reminder is now `doc-guard.sh`, which speaks only for the manifest, Room code, API code and infrastructure files, where the old one fired on every source edit.
- [x] T5 `.mcp.json` removed: CodeGraph is registered once for the machine.
- [x] T6 From the bootstrap (ads tier, android stack): `scripts/gate.sh` (this project's own gate command), `.githooks/pre-commit` and `pre-push`, the `release-readiness` skill, `docs/third-party.md`, `odd/tasks/_template.md`, and ignore rules for signing material.

## Checks

- `sh scripts/gate.sh`: BUILD SUCCESSFUL in 2m 25s, 535 tests, 0 failures, and `androidTest` compiled.
- `doc-guard.sh` with five sample paths: three reminders, two silent, as intended.
- `check-branch.sh` on this branch: exit 0.
- Not run: the instrumented suite (the user's), the backend's tests (nothing in `backend/` changed), the git hooks against a real push.

## Follow-ups, none started

- **The git hooks are not enabled.** `git config core.hooksPath .githooks` turns them on: no commit on `master`, and the gate before a push that changes code.
- **No licence file** in a public repository. Without one nobody else may use the code, which may be the intent; it should be a decision.
- **`docs/third-party.md` is empty.** Dependencies, fonts, icons and the article catalog need their terms checked before the first ad.
- **Release blockers** (in `AGENTS.md` → "Tier"): privacy policy, consent flow, data-safety form, account deletion, signed release with shrinking (`isMinifyEnabled` is false, `versionCode` is 1), CI (no `.github/`).
- **A LAN address is in the pushed history** of `bugfix/flowrow-compile-runtime-classpath-skew` (commit `23a0cea`). It is a private-range address; commit `5342889` on that branch removes it from the tree.
- Specs and prompts in `docs/` still name `CLAUDE.md` sections and the retired agents. They are history and were left as written.
