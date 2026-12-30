# Data flow — Ka0s Rating Master

## Lifecycle

- **File load.** Each setup file builds its module or its degradation stub.
- **`OnInitialize` (ADDON_LOADED).** The store, the migrations, the skin, the slash commands
  (`/rtm`, `/ratingmaster`) and the settings category.
- **`OnEnable` (PLAYER_LOGIN).** The launcher, then the latch: the `disabled` hold follows the stored
  `enabled`. A profile that has not closed the first-run skin picker gets it here.

## Event subscriptions

| Event | Handler | Why |
|---|---|---|
| `PLAYER_REGEN_DISABLED` | `addon:OnEnterCombat`, `addon:OnProbeCombat` | Combat ends test mode; an armed probe reads the fight |
| `MODIFIER_STATE_CHANGED` | the probe's own target | Only while `/rtm probe shift` is armed |

The first is registered from `NS.FEATURE_EVENTS` by the stand-up and dropped by the stand-down, which also
disarms the probe.

## The stand-down

Writing `enabled = false`, or a perf capture's hold, runs `NS.StandDown`: test mode ended, the skin picker
closed, every event, timer and bus registration dropped. The stand-up replays the bus record and
re-registers from current state (slash-commands-§7).

## General visibility

`NS.MayShow()` answers whether tooltips get this addon's text right now: no while stood down, else what the
General visibility setting says about combat. A tooltip module asks it before it writes anything.

## From a link to numbers

`NS.Reader.Read(link)` answers `{ link, equipLoc, classID, subClassID, stats, uncounted, set }`, or nil and why:
`"pending"` while the client is fetching the item, `"secret"` when part of it may not be read, nothing for what is
not gear. Nothing calls it yet.

- `Compat.ItemStats` comes first. A stat it leaves out is read from the tooltip's lines, and `Compat.SettleStat`
  joins the two so that each stat is counted once.
- `NS.LineText` knows a line by the client's own strings. A string and a line are both brought to one shape
  ("+13 Intellect" and "%c%s Intellect" are "+# intellect"), so a line is one table lookup in any language. The table is
  built on the first read, about 3 ms offline; one item then takes about 0.3 ms.
- Use and proc effects, set bonuses, and lines that look like a stat but match no string go in `uncounted`. A line
  whose number `GetItemStats` already gave is left out of it.
- `stats` uses the catalog's keys. Hit, crit, haste and the like hold the rating on the item there; the converter turns
  them into percentages. `Catalog.INPUTS` holds the few item stats that are no result: percentages printed on the
  item, and one weapon skill each.

## Test mode

`NS.ToggleTestMode` is the one handler behind `/rtm test`, the launcher entry and the settings checkbox.
Combat, the stand-down or a second toggle ends it, and each change is sent as `TEST_MODE_CHANGED`. The live
preview that shows sample items will subscribe to it.
