# Analysis — 20261230-143756

- **Addon:** Ka0s Rating Master 0.1.0
- **Verdict:** green
- **Commit:** 38ddcc0 (build/2026-12-30-rating-master)
- **Previous run:** none — this is the first

## Headline

The first recorded run, on the finished but unreleased addon. All four suites pass: lint is clean in 97 files, 389 of 392
cases pass with 3 skips and no failure, the 15 frame-budget checks are within budget, and no function is above CCN 15. The
WoW Forever profile, run at the same commit, gives the same: 389 passed, 0 failed, 3 skipped, and 15 of 15 budgets. This
is a baseline, not a release run.

## Suites

| Suite | Status | Result | Artifact | Moved since none |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 97 files | [`lint.txt`](lint.txt) | first run |
| tests (Retail) | pass | 389 passed, 3 skipped, 0 failed, 392 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | first run |
| tests (WoW Forever) | pass | 389 passed, 3 skipped, 0 failed, 392 total | run with `--no-bundle`, so no artifact | first run |
| perf | pass | 8 scenarios, budgets 15/15; also 15/15 on the WoW Forever profile | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | first run |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | first run |

| Metric | Value |
|---|---|
| Total NLOC | 12495 |
| Functions | 1806 |
| Avg NLOC / function | 6.0 |
| Avg CCN | 2.6 |
| Max CCN | 15 |
| Avg tokens / function | 57.9 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 0 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

The three skips are in [`tests.txt`](tests.txt). Two compare the vendored LibKa0s and its test kit with a LibKa0s checkout
beside the repo. This run was made in a git worktree with none there, so they compared nothing; both payloads were compared
by hand with the v1.149.0 tag for the audit of the same day ([`03_EVIDENCE.md`](../../audits/2026-12-30/03_EVIDENCE.md)).
The third is the kit's case for an addon whose diagnostics report leaves logging off. This one keeps the default, and the
case above it holds that.

## What moved

First run — nothing to diff against; every figure below is a baseline reading.

## Complexity watch list

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|

None.

## Actions

- Run the suite once in the owner's checkout, beside LibKa0s, so that the two vendor cases compare something. A skip is not
  a pass at the release gate (automated-tests-§3).
- The figures are the headless doubles'. No in-game capture exists yet; PERF-1 and PREV-7 in `docs/smoke-tests.md` are the owner's.
