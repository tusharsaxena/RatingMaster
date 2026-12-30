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

## Test mode

`NS.ToggleTestMode` is the one handler behind `/rtm test`, the launcher entry and the settings checkbox.
Combat, the stand-down or a second toggle ends it, and each change is sent as `TEST_MODE_CHANGED`. The live
preview that shows sample items will subscribe to it.
