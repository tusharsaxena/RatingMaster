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

First-time work on an item under 2 ms; a repeat hover under 0.1 ms with no garbage of its own. LibKa0s's separator makes
144 bytes each time it is drawn, which is the kit's stand-in: the library's own function makes none.

What keeps them:

| What | How | Where |
|---|---|---|
| A hover of an item seen before | Its answer, its lines and its colors are kept; the font strings of a line are looked up once | `Answer`, `ItemTip`, `TipBlock`, `TipLines.Left` and `Right` |
| The first answer | What you wear is read once for every item compared with it; the catalog's lists for this client are made once | `Answer`, `Catalog.List` |
| New gear | Your talents, most of the cost of reading a character on WoW Forever, are walked again only when they may have changed | `Context` |
| The client's strings | Learned six rows of the catalog a frame, from the idle moment after the login and out of combat (LibKa0s-Stepper-1.0). A hover that comes first finishes them at once | `LineText.Step`, `ItemTip` |

## Offline scenarios and frame budgets

`tests/perf.lua` (outside the gate, performance-§9) runs once per client profile. **Every figure here is offline**: the
headless mocks on a developer machine, not the game. No in-game capture has been taken yet.

It runs the frame-budget checks through `tests/_kit/perf_budget.lua` first (performance-§13). Each prints one `budget:`
line, held to its budget times the kit's machine factor (2) and to ceilings on bytes and client calls, which are in the
file with the date they were measured. Test mode's start and end, a change of a setting and of your numbers while the live
preview is up, and the diagnostics report are held to the owner's 16 ms. The hovers are in `tests/perf_hover.lua`, on a
made-up mage with something in every slot and own weights:

| Scenario | One iteration | Budget |
|---|---|---|
| `words_step` | The client's strings learned from nothing, by its largest step; every string the catalog asks for is there | 5 ms a step |
| `hover_first` | 8 hovers, nothing kept: the item and the worn one read, converted, compared, scored and drawn | 2 ms each |
| `hover_bag_sweep` | 30 different items hovered once, over ten kinds of slot | 2 ms each |
| `gear_change` | 8 times a chest put on, the new numbers, and a hover | 2 ms each |
| `hover_repeat` | 500 hovers over those 30 items again | 0.1 ms each |

Measured 2026-12-30, the slowest iteration divided by its hovers (the colors of stats, 2027-01-02, added 1 to 4% of bytes and took a third
and more off the client calls of a first hover; the times are as they were):

| | Retail | WoW Forever |
|---|---|---|
| `words_step`, largest step | 0.3 to 0.4 ms, 4 steps | 0.3 ms, 12 steps |
| `hover_first` | 1.1 to 1.4 ms, 85 KB, 14 client calls | 1.3 to 1.8 ms, 106 KB, 27 client calls |
| `hover_bag_sweep` | 0.9 to 1.0 ms, 71 KB | 1.0 to 1.2 ms, 94 KB |
| `gear_change` | 1.4 to 1.6 ms, 93 KB | 1.5 to 2.1 ms, 116 KB |
| `hover_repeat` | 0.09 to 0.1 ms, nothing | 0.09 to 0.12 ms, nothing |

- **A little over 0.1 ms in a slow run passes**, since the factor is 2. About a fifth of a repeat hover is the mock's own.
- **Garbage.** `hover_repeat` allocates 694 bytes in 500 hovers, and its ceiling is 6 KB: one table may be resized once, by
  where its keys landed in memory (1.2 KB). The least a hover could leave, 24 bytes, is 12 KB over the 500, so a
  real leak fails. `test_answer`, `test_item_tip` and `test_tip_lines` hold the same line in the gate.
- **Capture off is free** (performance-§2): `hover_repeat` runs through the `itemTip` and `itemAnswer` brackets with capture
  off and makes no garbage. `hoverRepeatOn` in the table under it is the same hover with capture on.
- **With every string of the WoW Forever client**, learning them all at once takes 3.3 ms in English and 4.9 ms in
  German, the slowest of four languages. In steps the longest frame is about 1 ms. Measured by hand, 2026-12-30; the client's files are not in this repo.

The settings pages this addon draws itself are in `tests/perf_settings.lua`, on a made-up mage with a weight for every stat
that takes one, so *My weights* is as full as it gets. The other pages are rows LibKa0s draws. A first draw is held to
50 ms, a click or a redraw to 16 ms, a step to 5 ms, and each has a ceiling on the widgets it asks for:

| Scenario | One iteration | Retail | WoW Forever |
|---|---|---|---|
| `statsOpen` | *Stats* drawn for the first time, with the first 16 rows of its list | 2.7 ms, 25 widgets | 3.0 ms, 25 widgets |
| `statsRows` | The other rows, by the largest step | 1.9 ms, 1 step | 4.8 ms, 3 or 4 steps |
| `statsRedraw` | The page drawn again, as another choice in *Stats for* does | 1.3 ms, 7 widgets | 1.5 ms, 7 widgets |
| `upgradeOpen` | *Upgrade figure* drawn for the first time, on *General* | 0.3 ms, 6 widgets | 0.3 ms, 6 widgets |
| `weightsTab` | The click between *General* and *My weights* | 2.3 ms, 78 widgets | 4.2 ms, 122 widgets |
| `weightsRedraw` | *My weights* drawn again, as another choice in *Weights for* does | 2.9 ms, 78 widgets | 3.2 ms, 122 widgets |
| `colorsOpen` | *Stat colors* drawn for the first time, two colors for every stat | 2.4 ms, 118 widgets | 6.8 ms, 216 widgets |
| `colorsRedraw` | The page drawn again, as its Defaults does | 3.3 ms, 116 widgets | 6.0 ms, 214 widgets |

Measured 2026-12-30, and the last two 2027-01-02, the slowest iteration of a few runs. AceGUI is the headless double here, so the times say little about
the game; the widgets and the client calls are the figures to watch.

In the game, the live preview's opening is timed by the debug console (`D:OpenTimer`), with the settings window's own opening as its
first part. PREV-7 in [smoke-tests.md](smoke-tests.md) reads the line. The fonts and the skin picker's faces load in the
library's idle slot after login (`fontPreload` and `skinPickerWarm` in `settings/OptionsSetup.lua`).

The orientation table after the checks has no limits: `settingsRead`, `mayShow`, the repeat hover with capture off and on,
the tooltip double alone (`tooltipFillOnly`), and the parts of a first hover (`itemFirstAnswer`, `characterRead`).

## Large data

None. Rating Master reads no ForeverDB data and declares `LibKa0s forever: no`.

## Taking an in-game capture

`/rtm perf` shows the steps. See [perf-analysis/README.md](perf-analysis/README.md).
