# Performance — Ka0s Rating Master

The harness is LibKa0s-Perf-1.0 (`core/PerfSetup.lua`), with captures in `RatingMasterPerfDB`.

## Buckets

| Bucket | What it times |
|---|---|
| `itemTip` | One fill of an item tooltip, the item's lines and the block. The library's guard brackets it |
| `itemAnswer` | `NS.Answer.For` inside it: reading, converting and comparing the item, and Pawn's value |
| `gameLines` | The game's own changes under one worn item: finding, checking and emptying them |

A bucket is bracketed in the gated shape (performance-§2):

```lua
local t0 = Perf.on and debugprofilestop()
-- ... work ...
if t0 then Perf.Note("bucketName", debugprofilestop() - t0) end
```

`tests/test_perf.lua` holds the declared set to what it can reach, so a bucket added without a case fails.

## The budgets this addon is built to

First-time work on an item under 2 ms; a repeat hover under 0.1 ms with no garbage. `tests/test_item_tip.lua`
and `tests/test_tip_lines.lua` hold the block and the text on item lines to no garbage of its own on a repeat; the times are not measured yet. LibKa0s's separator makes 144 bytes
each time it is drawn.

## Offline scenarios and frame budgets

`tests/perf.lua` (outside the gate, performance-§9) runs the frame-budget checks through
`tests/_kit/perf_budget.lua` first (performance-§13): test mode's start and end, a change of a setting and of your numbers while the live preview is up, and the diagnostics report.
Each prints one `budget:` line, held to the owner's 16 ms times the kit's machine factor and to the ceilings
in the file. Then the orientation table: `settingsRead` and `mayShow`.

## Large data

None. Rating Master reads no ForeverDB data and declares `LibKa0s forever: no`.

## Taking an in-game capture

`/rtm perf` shows the steps. See [perf-analysis/README.md](perf-analysis/README.md).
