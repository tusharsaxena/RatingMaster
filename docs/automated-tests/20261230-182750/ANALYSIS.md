# Analysis — 20261230-182750

- **Addon:** Ka0s Rating Master 0.1.0
- **Verdict:** green
- **Commit:** 35e35e2 (feat/2026-12-30-rating-master)
- **Previous run:** [20261230-162829](../20261230-162829/ANALYSIS.md), at 70bbeed

## Headline

The addon with use effects counted, a second copy of a worn item compared, no arrow on item lines, and the review of the first two
fixed. All four suites pass: lint is clean in 100 files, 432 of 433 cases pass with one skip and no failure, 15 of 15 budgets hold,
and no function is above CCN 15. The WoW Forever profile, run at the same commit, gives the same. Not a release run.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261230-162829 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 100 files | [`lint.txt`](lint.txt) | 3 files more |
| tests (Retail) | pass | 432 passed, 1 skipped, 0 failed, 433 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 18 cases more |
| tests (WoW Forever) | pass | 432 passed, 1 skipped, 0 failed, 433 total | run beside it, so no artifact | the same |
| perf | pass | 8 scenarios, budgets 15/15; also exit 0 on the WoW Forever profile | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | see below |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | see below |

| Metric | Value | Before |
|---|---|---|
| Total NLOC | 13796 | 12944 |
| Functions | 1938 | 1865 |
| Avg NLOC / function | 6.1 | 6.0 |
| Avg CCN | 2.6 | 2.6 |
| Max CCN | 15 | 15 |
| Avg tokens / function | 60.0 | 59.1 |
| Warnings (CCN > 15) | 0 | 0 |
| Files in the 1000–1500 band | 0 | 0 |
| Files over the 1500 cap | 0 | 0 |
| Blind files / crashed files | 0 / 0 | 0 / 0 |

The one skip is the kit's case for an addon whose diagnostics report leaves logging off. This one keeps the default, and the
case above it holds that.

## What moved

- **Tests:** the new cases cover the use effects from the line to the upgrade figure, the second copy, and the review's findings.
- **Bytes:** a first hover costs about 1.5% more, and the Upgrade figure page 28 KB and 3 widgets more for its new switch. The ceilings of
  that page and of the preview's redraw were raised for it (upgradeOpen 140100 to 168400 and 6 to 9 widgets, previewRedraw and
  previewValues 69000 to 70500). No time budget moved.

## Complexity watch list

None above CCN 15 and no file in a band. A run made minutes before this one had `readLine` in `modules/Reader.lua` at 16; part of it
became `readEffect`, and that run was not kept.

## Actions

- The figures are the headless doubles'. No in-game capture exists yet; PERF-1 and PREV-7 in `docs/smoke-tests.md` are the owner's.
