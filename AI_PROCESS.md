# AI_PROCESS

**Kit**: GitHub Spec Kit 1.5.2.dev0 (`specify init --here --integration claude`) · **Agent**: Claude Code 2.1.274 (VS Code) · **Model**: Claude Opus 5.5 (`claude-opus-5-5`)

## The cycle and its gates

One feature per screen (`001-stops-selection`, `002-stop-instructions`), each in its own branch and PR: constitution → specify → clarify → plan → tasks → analyze → implement → validation record, plus checklist and converge (`specs/*/analyze.md`).

- **Constitution**: my first attempt used a generic 21-section text (Riverpod, `app/`). It produced plans that didn't fit the task, so I **threw it away** and rewrote it around the task's rules: the service beats `API.md`, design fidelity, layer-first, mandatory tests, ADRs.
- **Clarify**: I answered every question. 001: totals, paging, route name, starting count. 002: drop-off photo, what success does, and one I raised myself (200 vs 250 characters → ADR 0002).
- **Plan**: `research.md` had to check `API.md` against the running `server.js`. All 24 differences were reproduced with `curl` (`docs/api-notes.md`).
- **Analyze**: **returned both** features before any code: 8 of 14 findings fixed (001), 7 of 12 (002), including both CRITICALs.
- **Implement**: `flutter analyze` and `flutter test` must pass after every phase; integration tests run against the live mock. `validation.md` says what was *not* checked.
- **Bug cycle**: `/speckit-bug-assess` → `bug-fix` for a design mismatch I found.
- **Checklist and converge**: a 30-item API-resilience checklist (I review it). Converge found 6 gaps in 001 and 3 in 002. I implemented the code ones; device-only checks stay open, on purpose.

## Where the agent was wrong

1. **Photos bypassing the network layer**: the 002 plan used `Image.network`, outside the single Dio client the constitution requires. Analyze → CRITICAL. I fixed the plan instead of weakening the constitution.
2. **A duplicate route hidden in an ADR**: the agent's ADR accepted that a create timeout plus a retry makes a second route. The spec said nothing, and the user saw "Couldn't create the route". Converge → HIGH. Now there is a separate message, and the trade-off is in the spec.
3. **A ticked task that wasn't done**: FR-039 says the A–Z bar never loads pages, and its task was `[X]`. Converge read the code, and the new test failed: a jump to "Z" requested page 2. Fixed.
4. **A UI element not in the design**: the agent's spec required a visible "Selected stops (n)" title, and it passed review because it matched the spec. I compared with the design and ran the bug cycle.
5. **Green tests, wrong layout**: the design-comparison task found A–Z letters over the section headers, a "✕" glyph missing from the font, and wrong photo gaps.
6. **Commit history**: for 002 the agent bundled the work into too few commits. I sent it back to commit per layer.

## What the kit gave and where it got in the way

- **Gave**: FR → task → test traceability; violations caught before code; clarify forced the decisions I would have left implicit.
- **Got in the way**: long artifacts (~300-line spec and tasks per screen); context compactions during implement. Analyze compares documents with each other, not with the design or the code, and a ticked task proves nothing until converge.

## Time and tokens (Claude Code session logs)

About 3.5 h for the final run (20 Dec 21:13 → 21 Dec 00:33), plus about 2 h on the discarded attempt and the submission pass. About 1.6 M output tokens in the final run (about 3.5 M in total) and about 210 M cache-read input tokens.
