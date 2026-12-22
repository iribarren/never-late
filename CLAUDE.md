@AGENTS.md

## Claude Code only

- `AGENTS.md` above is the source of the rules. Change a rule there, or in the `docs/agents/` file it points to, not here.
- **Dialogs, not prose.** An approval, the tutorial question and every either/or choice go through `AskUserQuestion`.
- **Skills** (`.claude/skills/`): `/feature`, `/spec`, `/bugfix`, `/test`, `/pr`, `/doc-check` and `release-readiness`.
- **Agents** (`.claude/agents/`): `project-manager-docs` writes specs; `android-engineer` writes the app code and its tests; `backend-engineer` and `devops-security-engineer` cover `backend/` and infrastructure. Specs and prompts written before August 2026 name `mobile-engineer` and `qa-engineer`: read both as `android-engineer`.
- **Hooks** (`.claude/settings.json`): `check-branch.sh` blocks edits on `master`, and a reminder fires when API or infrastructure code is edited.
- **Reviews.** When one is due by `AGENTS.md` → "Reviews", run `/code-review` medium on `<last reviewed boundary>..HEAD` without asking. Skip `app/schemas/`.
- The global guard blocks force pushes, tag pushes and publish commands, Gradle publish tasks included.
