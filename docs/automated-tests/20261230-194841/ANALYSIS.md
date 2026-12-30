# Analysis — 20261230-194841

- **Addon:** Ka0s Rating Master 0.1.0
- **Verdict:** green
- **Commit:** 72a44e9 (feat/2026-12-30-review-audit)
- **Previous run:** [20261230-182750](../20261230-182750/ANALYSIS.md), at 35e35e2

## Headline

The addon with every finding of the review and the second audit of 2026-12-30 fixed, and what an independent check of those fixes
found. All four suites pass: lint is clean in 101 files, 471 of 472 cases pass with one skip and no failure, 15 of 15 budgets hold,
and no function is above CCN 15. The WoW Forever profile, run at the same commit, gives the same. Not a release run.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261230-182750 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 101 files | [`lint.txt`](lint.txt) | 1 file more |
| tests (Retail) | pass | 471 passed, 1 skipped, 0 failed, 472 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 39 cases more |
| tests (WoW Forever) | pass | 471 passed, 1 skipped, 0 failed, 472 total | run beside it, so no artifact | the same |
| perf | pass | 8 scenarios, budgets 15/15; also exit 0 on the WoW Forever profile | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | see below |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | see below |

| Metric | Value | Before |
|---|---|---|
| Total NLOC | 14806 | 13796 |
| Functions | 2076 | 1938 |
| Avg NLOC / function | 6.2 | 6.1 |
| Avg CCN | 2.6 | 2.6 |
| Max CCN | 15 | 15 |
| Avg tokens / function | 60.7 | 60.0 |
| Warnings (CCN > 15) | 0 | 0 |
| Files in the 1000–1500 band | 0 | 0 |
| Files over the 1500 cap | 0 | 0 |
| Blind files / crashed files | 0 / 0 | 0 / 0 |

The one skip is the kit's case for an addon whose diagnostics report leaves logging off. This one keeps the default.

## What moved

- **Tests:** a case for each change the review made unnoticed, the debug lines, the disabled state with the addon's own timers and hooks.
- **Bytes and client calls:** no ceiling was raised. A first hover makes 0.6% more garbage, and every other budget is within a few
  hundred bytes of the run before.
- **Time:** other work was running on the machine, so the times are not comparable with the run before. All are inside their budgets.

## Complexity watch list

None above CCN 15 and no file in a band.

## Actions

- The figures are the headless doubles'. No in-game capture exists yet; PERF-1 and PREV-7 in `docs/smoke-tests.md` are the owner's.
