# Technical design: Ka0s Rating Master, second audit of 2026-12-30

Tests come first in every item, and both client profiles stay green.

**RTM-011.** In `addon:OnEnable`, where the profile has not closed the picker, replace the direct call with
`Stepper.WhenIdle("RatingMaster:skinPicker", fn)`, falling back to a two-second `NS.addon:ScheduleTimer` without the library.
`fn` asks again whether the picker was closed since, and then does nothing. That matters: `NS.MaybeShowSkinPicker` hides an
open picker on a profile that has seen it, so a late call would shut one the player opened with `/rtm skin`. It already
refuses while stood down and in combat. The queue runs a key once a session. The calls after a profile change and from
`/rtm skin` stay direct: a player asked for those. Say it in `docs/data-flow.md`, `docs/profiles.md` and INSTALL-2 (the picker
opens some seconds after the login). Tests: `OnEnable` on an unseen profile opens nothing and the idle moment opens it;
turned off in between, it stays closed; opened by the verb in between, it stays open.

**RTM-012.** Lines, each behind the gate and written on change (`NS.DebugChanged(key, ...)`, `NS.DebugOnce`):

| Tag | Where | Says |
|---|---|---|
| `[Tip]` | `modules/ItemTip.lua` `write`, `onItem` | why there is no block: loading, secret, hidden by General visibility, tooltip not writable, not gear; and when a loading item came or was given up |
| `[Char]` | `modules/Context.lua` `readWho` | your build, level and whether some of it could not be read |
| `[Score]` | `modules/Score.lua` | which source the figure took, when it changes |
| `[Compare]` | `modules/TipCompare.lua` `hide` | found but not hidden, and why |
| `[Init]` | `NS.STAND_UP`, through `NS.DebugAtEnable` | Pawn and RatingBuster, there or not |
| `[Compat]` | the `pcall` sites in `core/Compat*.lua` | the site and the message, once for each distinct error |

Never format a secret value; name its kind. Hand raw values to the sink, so nothing is built while logging is off.
Check first how `DebugChanged` and `DebugAtEnable` take their arguments in `libs/LibKa0s/DebugLogGates.lua`.
Add `## Not traced on purpose` to `docs/debug.md`: each hover that drew its block (the report counts them), each step of
the string learning, and the preview's redraws. The rule asks for the owner's ruling and its date there.
Tests: one for each tag, and one that nothing is built with logging off.

**RTM-013.** A table `NS.Live` in `settings/Schema.lua`, filled by `NS.ReadLive()`: `visibility`, and references to the
profile's `summary`, `lines`, `compare` and `upgrade` tables. Refill it after the migrations in `OnInitialize`, first
thing in the schema's `announce` (before the message goes out) and in `reloadProfile`. The six readers take their value
from it. References rather than copies keep the comparison of the weights by identity, and the suites that write into the
profile, working. Test: each of a write, *Reset all settings*, a page's Defaults, a profile switch, copy and reset
changes the next hover. The hover scenarios of `tests/perf.lua` must not get slower.

**RTM-014.** `Compat.OnPawnWindowClosed(function() if not NS.IsStoodDown() then Answer.Drop() end end)`. Nothing stale can survive,
because `Answer.Drop` runs at the stand-down too and no answer is made while down. Test: fire the hook while disabled.

**RTM-015.** In `tests/test_disabled.lua`: take the real armed timers after `OnEnable` as the baseline and check that they
and the "client words" stepper are gone (steps 1 and 4). In step 6 also fire the `ProcessInfo` and `SetItemTooltip` hooks,
Pawn's `OnHide` and the probe's item callback, each shown to have run. Call each grayed entry's handler (step 8). After the
second start check that a hover draws its block again (step 9). Give each negative its `-- red under:` line.

**RTM-016.** `NS.FadeHide(frame)` always, followed by `NS.Fader(frame):Finish()` where the settings are not shown; both
answer nothing harmful without the library (`NS.Fader` can be nil, so guard it). Test under `W.FadeMode("live")`:
close with the settings gone, and nothing fades when they come back.

**RTM-017.** A row in `## Documented deviations`: rule `standalone-windows` (*Title-bar controls*); the live preview carries a
close mark alone, though it is the addon's only window and the launcher's *Test mode* opens it; it is a child of the
settings window, closes with it and keeps no place, so a settings mark would open what is already open and a fold would
be of no use; re-check when it can stand without the settings. It needs the owner's yes. The code stays.

**RTM-018.** Add `Pawn` at the end of `## OptionalDeps`. In `DEPENDENCIES.md`, under *Runtime*, an entry "Optional: Pawn":
the upgrade figure can come from it (`core/CompatPawn.lua`); without it the figure uses your own weights. RatingBuster is
only looked for, so it needs neither. The load order changes: check that the figure still works with Pawn on (TIP-3).

**RTM-019.** `  - _dev` under `ignore:`.

**RTM-020.** In `docs/smoke-tests.md` *A use effect* becomes TIP-15 and *A second copy* TIP-16, and both join a row of the
summary. The older pair keeps its numbers. Frozen bundles are not touched.

**RTM-021.** A row `UseSpell(link)`: "the spell an item casts when you use it, or nil". In the hub 49 becomes 50. A test that
every `Compat` member is named in the page would keep it so.

**RTM-022.** Drop "On 2026-12-30 the first and the third exist."

**RTM-023.** `gh issue edit 1 --remove-label state:untriaged --add-label state:done`, and the same for 2. Needs the lead or the owner.

**RTM-024.** `Stepper.WhenIdle("RatingMaster:words", learn)` for the first start of a session, with `learn` asking
`NS.IsStoodDown()`. A key runs once a session, so a later stand-up goes on with the timer it has. A hover before that still
finishes the strings at once. Update the *When the client's strings are learned* row of `docs/settings-panel.md` and the
text in `docs/performance.md`.

**RTM-025.** `/dev-copilot:wow-revendor-standards`. Never by hand.
