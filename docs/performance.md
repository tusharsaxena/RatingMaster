# Performance — Ka0s Rating Master

The harness is LibKa0s-Perf-1.0 (`core/PerfSetup.lua`), with captures in `RatingMasterPerfDB`.

## Buckets

None yet. Nothing in the scaffold runs on a hot path, and an empty bucket would measure nothing. The tooltip
work declares the first ones, each bracketed in the gated shape (performance-§2):

```lua
local t0 = Perf.on and debugprofilestop()
-- ... work ...
if t0 then Perf.Note("bucketName", debugprofilestop() - t0) end
```

`tests/test_perf.lua` holds the declared set to what it can reach, so a bucket added without a case fails.

## The budgets this addon is built to

First-time work on an item under 2 ms; a repeat hover under 0.1 ms with no garbage. Nothing measures them yet.

## Offline scenarios and frame budgets

`tests/perf.lua` (outside the gate, performance-§9) runs the frame-budget checks through
`tests/_kit/perf_budget.lua` first (performance-§13): test mode's start and end, and the diagnostics report.
Each prints one `budget:` line, held to the owner's 16 ms times the kit's machine factor and to the ceilings
in the file. Then the orientation table: `settingsRead` and `mayShow`.

## Large data

None. Rating Master reads no ForeverDB data and declares `LibKa0s forever: no`.

## Taking an in-game capture

`/rtm perf` shows the steps. See [perf-analysis/README.md](perf-analysis/README.md).
