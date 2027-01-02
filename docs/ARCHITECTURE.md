# Architecture — Ka0s Rating Master

The engineer brief and the hub of the doc set (documentation-§3). Topic detail lives in the pages the
Documentation map lists; this file keeps a summary and one link per topic.

## Overview

Ka0s Rating Master adds two things to an item's tooltip: what the item's stats give your own character
(health, crit, attack power and so on), and what you gain or lose by wearing it. It draws in the game's
own tooltips. Its windows are the live preview, which opens beside the settings and never without them, and a one-time question
when EllesmereUI colors the stats too (`modules/ColorWindow.lua`).

Version 0.1.0 is built and has not been released. Four plain modules work out the numbers and know nothing of frames:

- the reader (`modules/Reader.lua`) says what an item's stats are;
- the converter (`modules/Converter.lua`) says what those give your character, from `modules/Context.lua`'s reading of it;
- the comparer (`modules/Comparer.lua`) says what a swap would change;
- the score (`modules/Score.lua`) says how big an upgrade that is.

`NS.Answer` runs all four for a link and keeps the result. `modules/ItemTip.lua` puts it on a tooltip: the text on the item's own
lines (`modules/TipLines.lua`) and the block under them (`modules/TipView.lua`, `modules/TipBlock.lua`).
`modules/TipCompare.lua` takes the game's own changes off the worn items' tooltips. The settings pages choose all of it
([settings-panel.md](settings-panel.md)), and `modules/Preview.lua` shows what they do on the made-up items of
`modules/SampleItems.lua`.

It is an Ace3 addon (AceAddon, AceDB, AceConsole, AceEvent, AceTimer) on LibKa0s v1.149.0, vendored
into `libs/LibKa0s/`, each major reached through a `core/*Setup.lua` descriptor with a degradation stub
(library-stack-§7). One codebase and one TOC serve both clients (`## Interface: 120107, 16001`); every
client difference goes through `core/Compat.lua` (clients-§3, [compat-layer.md](compat-layer.md)).

The infrastructure files started as Ka0s Better Who's, cut down to an addon that draws in tooltips. The layers of its two windows are `NS.Constants.LAYERS`.

## Module Map

`core/` holds the setup files, the addon object, the store and Compat; `modules/` the item reader, your
character's values, the converter, the comparer, the upgrade figure, the kept answers, the text on item lines, the stats' colors and who gives them, the tooltip block, the hiding of the game's own changes, the live preview and its sample items, the diagnostics sections and the in-game probe; `settings/` the schema, the slash dispatcher and the pages;
`defaults/` the one defaults tree, the stats' colors, the stat catalog, the default stat lists and WoW Forever's sourced formulas and talents, and what each class can use; `locales/` the enUS strings. Load order and every file's job: [module-map.md](module-map.md).

## Settings Schema

`RatingMasterDB` (AceDB) holds the profile (enabled, visibility, the fade, the skin, the upgrade figure's source and your own weights, the block's settings, the stats' colors and your stat lists) and a global part
(`schemaVersion`, the minimap table, the probe's records). Every setting is written through `NS.SetByPath`. The probe's records,
`probe.main`, `probe.shift` and `probe.combat`, are written by `store` in `modules/Probe.lua` alone and nothing changes them at load.
Every key, writer and migration: [schema.md](schema.md).

## Message Bus

Two messages, both heard by `modules/Preview.lua` alone. `NS.MSG` is strict, so a misspelled constant raises.

| Constant | Sent | Payload |
|---|---|---|
| `TEST_MODE_CHANGED` (`Ka0s_RatingMaster_TestModeChanged`) | by `core/RatingMaster.lua` whenever test mode turns on or off | the new state |
| `SETTINGS_CHANGED` (`Ka0s_RatingMaster_SettingsChanged`) | by `settings/Schema.lua` after every settings write, and by `core/RatingMaster.lua` once a profile was switched, copied or reset | the path; nil for a whole profile |

The tooltip hears neither: it compares its settings at each hover.

## Slash Commands

`/rtm` and `/ratingmaster`, over one LibKa0s-Slash-1.0 dispatcher with sixteen verbs. Never `/rm`, which is
Ka0s Range Master's. Verbs: [slash-dispatch.md](slash-dispatch.md).

## Event Subscriptions

All through `NS.FEATURE_EVENTS`, which the stand-down drops and the stand-up re-registers (slash-commands-§7).
`PLAYER_REGEN_DISABLED` ends test mode and starts the probe's combat check when one is armed. Fourteen more tell
`modules/Context.lua` that your gear, talents, role, level, numbers or known spells moved (a trainer teaching you to dual
wield is the one spell that counts); their handlers only set a mark. Eight of those
(level, talents, specialization, and your numbers) also redraw the live preview while it is up.
`MODIFIER_STATE_CHANGED` tells `modules/ItemTip.lua` that the key for full detail moved; `/rtm probe shift` hears it too, on
a target of its own, while it waits for its two key presses. The lifecycle and the latch:
[data-flow.md](data-flow.md).

## Taint Notes

The block reaches item tooltips through one `TooltipDataProcessor` callback, owned by LibKa0s-TooltipBlock-1.0. The
callback adds lines, font strings and textures, and never calls `Show` or measures the tooltip: under the hood either can
be secret, or taint. Forbidden tooltips are left alone.

It also reads and writes the item's own lines, on those two tooltips and on the worn-item ones beside them. A line's
text can be secret, so `Compat.LineOf` checks that first and such a line is passed over. A line written with `SetText`
is tainted until the client writes it again, which it does at every fill. The client calls `Show` itself after the
callback (`TooltipDataHandler.lua`, `InternalProcessInfo`), and that makes room for the longer line.

Two things run outside that callback, both out of combat alone and both on the game's own `GameTooltip` or
`ItemRefTooltip`:

- The text for an item that was still loading is added late, with `SetText`, `AddLine` and one `Show`.
- When the key for full detail moves over a tooltip whose owner has no `UpdateTooltip` (a chat link), the client is
  asked to fill it again (`RefreshData`, under `pcall`). Blizzard's fill then runs from our code and what it writes is
  tainted until the next hover fills it afresh. A bag or character sheet item is never asked: the client refills it itself.
  Filling again wipes the lines an owner added by hand after `SetHyperlink`, so it is asked only for an item there is an
  answer for, on a tooltip with exactly the lines the client's own fill left. A post-hook on the two tooltips' `ProcessInfo`
  (`Compat.HookFilled`), put on once, counts them after every addon's callback. It reads the count and writes nothing.

The game's own changes under a worn item are written after that item's callback, so they are reached by a post-hook
(`hooksecurefunc`) on `TooltipComparisonManager.SetItemTooltip`, put on once. No Blizzard function is replaced or called,
the manager's tables are only read, and nothing of the game's is written but `SetText("")` on those lines. It runs before
the game sizes the tooltip (`AnchorShoppingTooltips`), so this addon calls no `Show` there and reads no size. The client is
asked for the same changes (`GetItemComparisonDelta`, not protected), and unless every line reads as it answered, with
nothing hidden, no line is touched. The hook never works out an answer: that could fill Pawn's tooltip in the middle of the
game's own comparison. What it assumes is in `core/CompatCompare.lua` alone.

The live preview is an ordinary frame made as a child of the game's `SettingsPanel`, so that it hides with it. Nothing on
that window is hooked, written or called but for reading whether it shows, its edges, scale and level. The tooltip in the
preview is our own, made of the client's `GameTooltipTemplate` and filled with `AddLine`. No item, link or tooltip data
is ever set on it, so no item callback runs for it. It opens out of combat alone, and combat hides it, which an
unprotected frame may do.

This addon makes nothing secure. The two post-hooks above, on `ProcessInfo` and on `SetItemTooltip`, are the only Blizzard
functions it hooks. One script hook sits on Pawn's own window, on its
`OnHide`, to forget kept figures. `/rtm probe shift` adds one item callback through
`TooltipDataProcessor`, which stays for the session, writes nothing to a tooltip and does nothing unless armed. The settings panel and Reset all settings refuse in
combat through the library (options-ui-§2).

## Known Limitations

No smoke result is recorded yet, and what the client's conversion functions answer has been read on WoW Forever
alone, outside combat. The whole list, with every WoW Forever talent that is left out and why:
[known-limitations.md](known-limitations.md).

## Documentation map

### Required (documentation-§3, Tier 1)

| Doc | Covers |
|---|---|
| `ARCHITECTURE.md` | This file: the hub, the registers and the deviations |
| `scope.md` | What Rating Master answers, and what it deliberately leaves alone |
| `module-map.md` | Every non-vendored file, its responsibility, the load order and the per-client table |
| `schema.md` | The SavedVariables shape, every default, its writers and the migrations |
| `settings-panel.md` | The `Page \| Covers` table and the page, tab and row tree |
| `data-flow.md` | Lifecycle, events, the stand-down, General visibility and test mode |
| `common-tasks.md` | Recipes: a setting, a slash verb, a message, a locale string, a perf bucket |

### Conditional (documentation-§3, Tier 2)

| Doc | Status | Trigger |
|---|---|---|
| `debug.md` | Present | The diagnostics dump is a debug surface (debug-logging-§14) |
| `midnight-quirks.md` | Present | Clients includes Retail; holds the vendored Retail catalog |
| `forever-quirks.md` | Present | Clients includes Forever; holds the vendored Forever catalog |
| `slash-dispatch.md` | Present | Eight verbs or more in `NS.COMMANDS` (16 on 2026-12-30) |
| `profiles.md` | Present | The Profiles page ships in the options UI |
| `compat-layer.md` | Present | `core/Compat.lua` holds more than three function members (52 with `core/CompatStats.lua`, `core/CompatPawn.lua`, `core/CompatTooltip.lua` and `core/CompatCompare.lua` on 2027-01-02) |
| `perf-analysis/README.md` | Present | The performance harness is wired (`core/PerfSetup.lua`) |
| `forever-probes.md` | Present | The stat functions, items and tooltips are unmeasured on WoW Forever |
| `known-limitations.md` | Present | Known Limitations, with its table of left-out talents, is over 60 lines |
| `message-bus.md` | Not applicable | Two messages, fewer than ten |
| `taint.md` | Not applicable | Taint Notes is under 60 lines |

### Verification and record (documentation-§3)

| Doc | Covers |
|---|---|
| `testing.md` | How to run the harness under both profiles and lint; the green commit gate |
| `smoke-tests.md` | The in-game smoke-test suite, on Retail and WoW Forever |
| `test-cases.md` | The generated case inventory (authoritative pass count) |
| `performance.md` | The addon performance page: buckets, brackets, budgets, the capture workflow |
| `automated-tests/README.md` | What the automated-test record is and how to produce it |
| `automated-tests/RESULTS.md` | One row per run; generated by the runner, never hand-edited apart from the watch list's `Disposition` column (automated-tests-§4) |

### Addon-specific (documentation-§3, Tier 3)

| Doc | Covers |
|---|---|
| `retail-probes.md` | `forever-probes.md`'s twin: the same in-game check and its steps on Retail |

Frozen and generated material is out of the map and named once per directory (documentation-§3):
`docs/audits/`, `docs/reviews/`, `docs/automated-tests/<run>/`, `docs/perf-analysis/<run>/`,
`docs/revendor/<date>-v<tag>/`, `docs/seed-research/<date>-<flavor>/`, `docs/test-sim/<date>/`,
`docs/settings-rework/<date>/`, `docs/superpowers/` and `docs/investigations/`. The spec
and the plan this addon is built from are kept outside the repo, in the collection's planning workspace.

## Documented deviations

| Rule | What differs | Why | Decided | Re-check trigger |
|---|---|---|---|---|
| clients-§2 | Rating Master has no row in the roster (`standards/ADDONS.md` in WowAddonStandards), so its clients are declared here and in `CLAUDE.md` alone | The owner's ruling: the addon is not added to the roster until they say so | 2026-12-30 | The owner asks for the row |
| skinning-§6 | No HUD companion, no HUD row in Scope and no step under `skin.fullSkinReset` | The addon draws no HUD: its text is in the game's tooltips, and its one frame is the live preview on the settings window. `git grep -n "CreateFrame(" core modules settings` finds the preview's own frames and the drag list's host, all of them on the settings window | 2026-12-30 | The addon draws something of its own over the world |
| skinning-§10 | Opening the skin picker does not start this addon's preview. Its eye does, and closing the picker puts back what the eye changed | The preview is test mode, which opens the settings window. At a first login nobody asked for that, and the addon's own surface, the game's tooltips, is there anyway. The owner confirmed it on 2026-12-30 | 2026-12-30 | The preview can show without the settings, or the owner wants it |
| standalone-windows (*Title-bar controls*) | The live preview has a close mark alone, though it is the addon's only window | It is a child of the settings window, closes with it and keeps no place, so a settings mark would open what is open already and a fold would be of no use. The owner confirmed it on 2026-12-30 | 2026-12-30 | The preview can stand without the settings |
| skinning-§7, skinning-§9 | The names of stats on item tooltips have colors of their own (`defaults/StatPalette.lua`), the same in every skin, and their settings start from those colors and not from the skin's | They carry a meaning the player learns by heart, and match EllesmereUI's where it colors a stat. Aura Master's own colors are the precedent. The gray of the added amounts, gain and loss still follow the skin | Owner, 2027-01-02 | The standard gains a rule for colors that carry a meaning |

### Files over the 1500-line cap

Nothing is over the cap today.
