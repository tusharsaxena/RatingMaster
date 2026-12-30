# Automated test results

<!-- Regenerated whole by tests/_kit/run-automated-tests.sh on every run. -->
<!-- This file is OVERWRITTEN IN PLACE — the git history of this one path is the trend line. -->
<!-- Everything here is generated EXCEPT the watch list's Disposition column. -->

One row per run. The frozen evidence for each is in the dated folder beside this file;
the analysis of a given run is its `ANALYSIS.md`.

**`lint` and `tests` gate the run and gate the commit** (`testing-§4`).
**`perf` and `complexity` never fail a run and never block a commit** — they are recorded,
read and compared, not thresholded (`performance-§9`, `performance-§10`).

**The tag is gated on all four suites at `pass`, plus zero functions above CCN 15**
(`automated-tests-§3`, *The release gate*), evaluated by `/dev-copilot:bump-version` from the
`manifest.json` the release run writes — not by this script, whose exit code is unchanged.

A `skip` is a suite that did not run at all. It is never a pass, and at the release gate it is
**NOT EVALUATED** rather than passed: install the tool and re-run. A `—` is a suite that was
not selected, which is a different fact again.

The **Tests** cell reads `passed/skipped/total`.

**Commit** is the short sha the run measured and **Tree** is whether that tree was clean at the
time. Both are read from git by the runner; neither is ever typed. A **dirty** row measured bytes
that no sha can bring back, so it is kept as an experiment honestly labeled rather than dropped —
and a release record is refused outright on a dirty tree, so no release row can be one.

A row reading `unknown` in both cells was recorded before the runner emitted them. That is what
the record holds about those runs — it is not `clean`, and it is not reconstructed from git
archaeology, for the same reason a skip is never a pass (`automated-tests-§4`).

| Run | Commit | Tree | Version | Lint w/e | Files | Tests | Perf | NLOC | Funcs | Avg NLOC | Avg CCN | Max CCN | CCN warn | Verdict |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| [`20261230-194841`](20261230-194841/) | `72a44e9` | clean | 0.1.0 | 0/0 | 101 | 471/1/472 | pass (budgets 15/15) | 14806 | 2076 | 6.2 | 2.6 | 15 | 0 | **green** |
| [`20261230-182750`](20261230-182750/) | `35e35e2` | clean | 0.1.0 | 0/0 | 100 | 432/1/433 | pass (budgets 15/15) | 13796 | 1938 | 6.1 | 2.6 | 15 | 0 | **green** |
| [`20261230-162829`](20261230-162829/) | `70bbeed` | clean | 0.1.0 | 0/0 | 97 | 414/1/415 | pass (budgets 15/15) | 12944 | 1865 | 6.0 | 2.6 | 15 | 0 | **green** |
| [`20261230-143756`](20261230-143756/) | `38ddcc0` | clean | 0.1.0 | 0/0 | 97 | 389/3/392 | pass (budgets 15/15) | 12495 | 1806 | 6.0 | 2.6 | 15 | 0 | **green** |

## Test suite

**472 cases** — 471 passed, 0 failed, 1 skipped. The generated inventory
[`20261230-194841/test-cases.md`](20261230-194841/test-cases.md) is the authority on which cases existed at this run;
`docs/test-cases.md` is that same list at HEAD.

Moved **433 → 472** since the previous run.

**1 case(s) reported a `skip`.** A skip is counted in the total and never in `passed`, and at
the release gate it is NOT EVALUATED rather than passed (`automated-tests-§3`).

## Lint

**0 warnings / 0 errors over 101 files** (`luacheck .`).

Read that figure with its scope attached: `.luacheckrc` excludes 6 path(s) from it — `libs/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `_dev/`, `tests/_kit/` —
so nothing under them is in the count above. A `0/0` that never moves is partly a statement about
what was never looked at, which is why the exclusions are NAMED here on every run rather than left
to whoever thinks to open `.luacheckrc`.

## Perf

**8 scenarios** from `tests/perf.lua`; the measurements are in
[`20261230-194841/perf.json`](20261230-194841/perf.json).

| `scenario` | `iters` | `ms/iter` | `api/iter` | `bytes/iter` |
|---|---|---|---|---|
| `settingsRead` | 10000 | 0.00056 | 0.0 | 0.0 |
| `mayShow` | 10000 | 0.00013 | 0.0 | 0.0 |
| `hoverRepeatOff` | 2000 | 0.10586 | 0.0 | 1.6 |
| `hoverRepeatOn` | 2000 | 0.13366 | 4.0 | 1.9 |
| `tooltipFillOnly` | 2000 | 0.00616 | 0.0 | 0.0 |
| `itemFirstAnswer` | 500 | 1.03936 | 8.0 | 58358.5 |
| `itemFirstHover` | 500 | 1.45263 | 14.0 | 76166.6 |
| `characterRead` | 500 | 0.19016 | 85.0 | 8656.1 |

**Frame budgets: 15 of 15 checks within budget** (`performance-§13`; the kit's
`perf_budget.lua`: ms against the budget times the machine factor, the other figures against
their ceilings).

| Check | Kind | Result | Figures |
|---|---|---|---|
| `testModeToggle` | transition | ok | `ms=2.241/32 bytes=523978/655600 api=182/186` |
| `previewRedraw` | frame | ok | `ms=0.761/32 bytes=56269/70500 api=16/17` |
| `previewValues` | frame | ok | `ms=1.306/32 bytes=56269/70500 api=42/46` |
| `reportDiagnostics` | frame | ok | `ms=0.848/32 bytes=68427/70600 api=5/6` |
| `words_step` | step | ok | `ms=0.434/10 bytes=152950/156100 api=0/0 steps=4/4` |
| `hover_first` | frame | ok | `ms=13.726/32 bytes=620388/706800 api=112/114` |
| `hover_bag_sweep` | frame | ok | `ms=35.418/120 bytes=1981922/2212400 api=395/403` |
| `gear_change` | frame | ok | `ms=12.150/32 bytes=688654/776800 api=800/816` |
| `hover_repeat` | frame | ok | `ms=66.530/100 bytes=748/6144 api=0/0` |
| `statsOpen` | open | ok | `ms=4.811/100 bytes=1164975/1188100 api=101/104 widgets=25/25` |
| `statsRows` | step | ok | `ms=1.822/10 bytes=459408/468600 api=34/35 steps=1 widgets=5/5` |
| `statsRedraw` | transition | ok | `ms=1.033/32 bytes=129144/131600 api=7/8 widgets=7/7` |
| `upgradeOpen` | open | ok | `ms=0.675/100 bytes=165062/168400 api=6/7 widgets=9/9` |
| `weightsTab` | transition | ok | `ms=2.332/32 bytes=776685/831800 api=7/8 widgets=74/78` |
| `weightsRedraw` | transition | ok | `ms=2.207/32 bytes=793221/848700 api=7/8 widgets=74/78` |

`perf` never fails a run and never blocks a commit — it is recorded, read and compared, not
thresholded (`performance-§9`). It does gate the **tag** (`automated-tests-§3`).

## Complexity watch list

Current as of [`20261230-194841`](20261230-194841/) — **this run's measurement, not its diff.** Max CCN **15** across 2076
functions, **0** of them warned on; 0 file(s) in the 1000–1500 band and 0 over the 1500 cap
(`layout-§1`).

Every row below is generated from this run's own `lizard` output. **The `Disposition` column is
the one authored cell in this file** (`automated-tests-§4`, *the one boundary*): it is carried
forward verbatim while its entry is unchanged, and left **blank** when the entry is new — a blank
cell is this file saying something crossed and nobody has ruled on it yet.

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|

None.

`lizard` counts every `and`/`or` short-circuit as a decision, so in Lua a run of
`t.k = rec.k or D.k` defaulting lines scores high with no visible branching at all: a large CCN
here usually means *this function defaults or guards a lot of fields* rather than *this function
is tangled*, and the two want different fixes (`performance-§10`).

