# Analysis — 20261230-162829

- **Addon:** Ka0s Rating Master 0.1.0
- **Verdict:** green
- **Commit:** 70bbeed (feat/2026-12-30-rating-master)
- **Previous run:** [20261230-143756](../20261230-143756/ANALYSIS.md), at 38ddcc0

## Headline

The addon after the owner's feedback and two reviews of it. All four suites pass: lint is clean in 97 files, 414 of 415 cases
pass with one skip and no failure, 15 of 15 budgets hold, and no function is above CCN 15. The WoW Forever profile, run at the
same commit, gives the same. Not a release run.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261230-143756 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 97 files | [`lint.txt`](lint.txt) | none |
| tests (Retail) | pass | 414 passed, 1 skipped, 0 failed, 415 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 23 cases more, 2 skips fewer |
| tests (WoW Forever) | pass | 414 passed, 1 skipped, 0 failed, 415 total | run beside it, so no artifact | the same |
| perf | pass | 8 scenarios, budgets 15/15; also exit 0 on the WoW Forever profile | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | see below |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | see below |

| Metric | Value | Before |
|---|---|---|
| Total NLOC | 12944 | 12495 |
| Functions | 1865 | 1806 |
| Avg NLOC / function | 6.0 | 6.0 |
| Avg CCN | 2.6 | 2.6 |
| Max CCN | 15 | 15 |
| Avg tokens / function | 59.1 | 57.9 |
| Warnings (CCN > 15) | 0 | 0 |
| Files in the 1000–1500 band | 0 | 0 |
| Files over the 1500 cap | 0 | 0 |
| Blind files / crashed files | 0 / 0 | 0 / 0 |

The one skip is the kit's case for an addon whose diagnostics report leaves logging off. This one keeps the default, and the
case above it holds that. The two vendor cases, skipped last time in a worktree without LibKa0s beside it, ran here and pass.

## What moved

- **Tests:** the new cases cover the short item lines, the gems, the carry-over of lists and weights and the reviews' findings.
- **Bytes:** the preview's frames rose (50293 to 55877) with the text on its item lines; the first hover fell (647098 to 607338).
  Some byte ceilings are higher than in the previous run (hover_first 663500 to 706800, previewRedraw 60900 to 69000), so
  15 of 15 is not against the same limits. No time budget moved.
- **Weights:** 74 widgets on the My weights tab where there were 78: attributes that do nothing for the build are not offered.

## Complexity watch list

None above CCN 15 and no file in a band. A run made minutes before this one had `learnRow` in `modules/LineText.lua` at 16; its
last part became `learnSchools`, and that run was not kept.

## Actions

- The figures are the headless doubles'. No in-game capture exists yet; PERF-1 and PREV-7 in `docs/smoke-tests.md` are the owner's.
