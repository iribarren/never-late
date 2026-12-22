# Design in the workflow

Reference for agents and developers, moved out of `CLAUDE.md` on 2026-12-22. The rules are in [`AGENTS.md`](../../AGENTS.md); this file has the detail and the reasons.

## Design in the Workflow

Design is a **first-class part of every feature**, not an afterthought or an optional reference. The
app has a visual direction; the workflow must keep the shipped UI converging on it instead of drifting.
This section is binding wherever the New Feature Workflow references it.

### Source of truth: the master mockup (north star)

- [`docs/mockups/rediseno-ux-ui.html`](docs/mockups/rediseno-ux-ui.html) is the **single visual source
  of truth** — the "north star" for the app's look (brand color, hierarchy, task-card treatment,
  progress bars, bottom nav, etc.). It is *direction*, not production code: do not copy its HTML/CSS,
  translate its **intent** into Compose using the app's real theme (`ui/theme/` — `NeverLateExtras`,
  the type scale, Material 3 tokens).
- The mockup shows the **aspirational end-state across many features at once**. No single feature
  implements all of it; each feature delivers **its slice**. Because the whole thing is never built in
  one go, we track which slices are done vs pending — otherwise the gap silently compounds (which is
  exactly what happened before feature 18: the palette landed in feature 16, but branded app bars and
  task-card progress bars were deferred and then forgotten).
- [`docs/mockups/README.md`](docs/mockups/README.md) is that **tracking table**: mockup element →
  owning feature → status (✅ done / 🟡 partial / ⬜ pending). It is updated in the **Design review**
  step of every feature that touches UI, and is the canonical answer to "why does the app not yet look
  like the mockup?" — the pending rows *are* the backlog.

### Visual & UX Design section (in every spec)

The `project-manager-docs` spec MUST include a **Visual & UX Design** section that, for this feature's
screens:

- Names the **slice of the master mockup** this feature implements (link the relevant screen/element),
  and explicitly states what visual polish is **deferred** (and to where — a future feature or a
  pending row in the tracking table). Deferring is fine; deferring *silently* is not.
- Lists **visual acceptance criteria** alongside the behavioural ones — concrete, checkable statements
  (e.g. "task cards show a time-elapsed progress bar using `NeverLateExtras` urgency colors", "the top
  bar uses the brand container color", "touch targets ≥ 48dp", "layout reflows at the largest font
  scale"). These are part of *done*, verified in the Design review step.
- Reuses the app's **theme tokens and existing components** rather than inventing one-off styling —
  the same "extend, don't duplicate" rule that applies to logic applies to UI.

### Design review (gate, before commit)

After implementation + tests, verify the built UI against the spec's **visual acceptance criteria** and
the feature's mockup slice (`/run` to see it in the real app where practical), then update
`docs/mockups/README.md`. A feature that touches UI is **not done** until its visual ACs pass and the
tracking table reflects reality. Missing visual ACs are treated like a failing test, not a nice-to-have.
