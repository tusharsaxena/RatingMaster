# Architecture — Ka0s Rating Master

The engineer brief and the hub of the doc set (documentation-§3). Topic detail lives in the pages the
Documentation map lists; this file keeps a summary and one link per topic.

## Overview

Ka0s Rating Master adds two things to an item's tooltip: what the item's stats give your own character
(health, crit, attack power and so on), and what you gain or lose by wearing it. It draws in the game's
own tooltips and has no window.

Version 0.1.0 is being built one piece at a time. This scaffold (RM-SCAF) is the shell the pieces land
in: the settings, the slash commands, the launcher, test mode's switch and the diagnostics report. The
reader (RM-READ) can say what an item's stats are. Nothing is added to a tooltip yet.

It is an Ace3 addon (AceAddon, AceDB, AceConsole, AceEvent, AceTimer) on LibKa0s v1.149.0, vendored
into `libs/LibKa0s/`, each major reached through a `core/*Setup.lua` descriptor with a degradation stub
(library-stack-§7). One codebase and one TOC serve both clients (`## Interface: 120107, 16001`); every
client difference goes through `core/Compat.lua` (clients-§3, [compat-layer.md](compat-layer.md)).

The infrastructure files started as Ka0s Better Who's, cut down to an addon with no frame.

## Module Map

`core/` holds the setup files, the addon object, the store and Compat; `modules/` the item reader, the
diagnostics sections and the in-game probe; `settings/` the schema, the slash dispatcher and the pages;
`defaults/` the one defaults tree and the stat catalog; `locales/` the enUS strings. Load order and every file's job: [module-map.md](module-map.md).

## Settings Schema

`RatingMasterDB` (AceDB) holds the profile (enabled, visibility, the fade and the skin) and a global part
(`schemaVersion`, the minimap table, the probe's records). Every write goes through `NS.SetByPath`. Every key, writer and
migration: [schema.md](schema.md).

## Message Bus

One message, `NS.MSG.TEST_MODE_CHANGED` = `Ka0s_RatingMaster_TestModeChanged`, sent with the new state
whenever test mode turns on or off. Nothing subscribes yet; the settings preview will. `NS.MSG` is
strict, so a misspelled constant raises.

## Slash Commands

`/rtm` and `/ratingmaster`, over one LibKa0s-Slash-1.0 dispatcher with sixteen verbs. Never `/rm`, which is
Ka0s Range Master's. Verbs: [slash-dispatch.md](slash-dispatch.md).

## Event Subscriptions

`PLAYER_REGEN_DISABLED` alone, through `NS.FEATURE_EVENTS`: combat ends test mode, and starts the probe's combat
check when one is armed. The stand-down drops it and the stand-up re-registers it (slash-commands-§7).
`MODIFIER_STATE_CHANGED` is heard only while `/rtm probe shift` waits for its two key presses. The lifecycle and the latch:
[data-flow.md](data-flow.md).

## Taint Notes

Nothing secure, and nothing hooks a Blizzard function. `/rtm probe shift` adds one item callback through
`TooltipDataProcessor`, which stays for the session, writes nothing to a tooltip and does nothing unless armed. The settings panel and Reset all settings refuse in
combat through the library (options-ui-§2).

## Known Limitations

- The addon adds nothing to a tooltip yet. The converter, comparer and tooltip block come next.
- A stat that `GetItemStats` leaves out, on a line whose words are in none of the client's strings, is listed as
  not counted. An effect's own description can be such a line.
- Item lines, Summary, Stats, Comparison and Upgrade figure are pages with a sentence and no settings.
- Test mode turns on and off, and shows nothing: the live preview has not been built. The first-run skin
  picker turns it on too, for the same nothing.
- The logo is the collection's Ka0s shield, standing in until Rating Master has its own.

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
| `compat-layer.md` | Present | `core/Compat.lua` holds more than three function members (14 with `core/CompatStats.lua` on 2026-12-30) |
| `perf-analysis/README.md` | Present | The performance harness is wired (`core/PerfSetup.lua`) |
| `forever-probes.md` | Present | The stat functions, items and tooltips are unmeasured on WoW Forever |
| `message-bus.md` | Not applicable | One message, not more than ten |
| `known-limitations.md` | Not applicable | Known Limitations is under 60 lines |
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
`docs/settings-rework/<date>/`, `docs/superpowers/` and `docs/investigations/`. None exists yet. The spec
and the plan this addon is built from are kept outside the repo, in the collection's planning workspace.

## Documented deviations

| Rule | What differs | Why | Decided | Re-check trigger |
|---|---|---|---|---|
| The roster (`standards/ADDONS.md` in WowAddonStandards lists every addon of the collection) | Rating Master has no row | The owner's ruling: the addon is not added to the roster until they say so | 2026-12-30 | The owner asks for the row |

### Files over the 1500-line cap

Nothing is over the cap today.
