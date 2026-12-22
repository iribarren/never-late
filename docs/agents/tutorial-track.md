# Tutorial track

Reference for agents and developers, moved out of `CLAUDE.md` on 2026-12-22. The rules are in [`AGENTS.md`](../../AGENTS.md); this file has the detail and the reasons.

## Tutorial Track (optional)

The repo doubles as a Spanish Kotlin/Android tutorial (`tutorial/`, features 01–20). **This is now an
optional track, decided per feature — not an obligation.** Plenty of work is product change that
teaches nothing new, and those features ship with no lesson.

**Ask, don't assume.** When starting a feature, ask the user whether it carries a lesson **before**
writing the spec, using an `AskUserQuestion` dialog (not prose) with these options:

- **Sí, con lección** — the feature introduces concepts worth teaching.
- **No** — product change only.
- **Decidir al final** — revisit after implementation, before committing.

Record the answer in the spec as a `Tutorial:` field. The spec's approval then covers it, and
`/doc-check` audits the lesson **only if the spec asked for one**.

**If the feature carries a lesson**, the existing rules apply unchanged:

- Write it in **Spanish** as `tutorial/NN-topic.md`, explaining the new concepts and walking through
  the code that was written.
- **Never renumber a shipped lesson** — the `feature NN` number is coupled 1:1 to hundreds of code
  comments, tests and git history. Interleave with letter suffixes instead (`03b`, `13d`).
- Flip its status to ✅ in **both** `docs/conceptos-pendientes.md` and `tutorial/README.md`.

**If it does not**, no lesson is written, no number is reserved, and the feature simply stays out of
the tutorial track. Everything else in **Documentation Update** still applies.

`docs/conceptos-pendientes.md` is the **backlog of the tutorial track** (Kotlin concepts still
unexplained, one ready-to-paste session starter each) — it is *not* the product roadmap, and its
pending slots (**10b, 21**) are opportunities, not commitments.

`docs/prompts/` is broader than that track: it holds a session starter per feature, **shipped and
pending alike** (shipped prompts are kept, and specs cite them as `Prompt origen`). Three documents
index it, by where the work came from: `conceptos-pendientes.md` (tutorial slots),
`docs/ideillas.md` (product ideas from the user) and `docs/diferidos.md` (work this project's own
specs deferred in their *Out of Scope* / *Risks* sections). None of the three is a commitment.

Independently of any lesson, **keep the code exemplary**: clear names, small functions, and a comment
in English where a non-obvious concept first appears.
