# Deviations: Ka0s Rating Master, 2026-12-30

Measured against standard v2.152.0. Grades are impact, not rule strength; each entry says whether the rule is a MUST.

## Tally

| Basis | High | Medium | Low | Info | Total | MUST failures |
|---|---|---|---|---|---|---|
| Headline: roots only | 0 | 0 | 7 | 4 | **11** | **9** |
| Including `derived from` dependents | 0 | 0 | 7 | 4 | **11** | **9** |
| Still open after `38ddcc0` and this bundle | 0 | 0 | 1 | 1 | **2** | **1** |

Nothing found loses saved data, raises an error, or gives a wrong number. No finding depends on another.

## Low

**RTM-001. The settings pages this addon builds itself have no frame budget.** `performance-§13` (MUST). **Fixed.**
*Stats* carries a drag list and *My weights* asks for up to 122 widgets, and `tests/perf.lua` drew neither.
Fix: a scenario for each first draw, for the stepped rows, for the tab click and for the redraw, with widget and call ceilings by client.

**RTM-002. No `## Fixed by design` section.** `options-ui-§27` (MUST). **Fixed.**
What has no setting was in code comments alone.
Fix: the register at the end of `docs/settings-panel.md`, eleven rows.

**RTM-003. Faces load in the picker's or a page's first frame.** `performance-§13` (MUST). **Fixed.**
The options descriptor passed neither `fontPreload = "idle"` nor `skinPickerWarm = "idle"`, so the skin picker's first open loads every skin's face in its own frame.
Fix: both opt-ins, a case that sees the two jobs queued, and the disable suite bringing the library's queue past the login.

**RTM-004. The suite never calls the kit's glyph guard.** `localization-§7` (MUST). **Fixed.**
No string on screen was at fault: the guard's four hits are patterns that are matched and never drawn.
Fix: one case over every display string, and the three lines marked as data.

**RTM-006. The writer of the probe's records is not named.** `architecture-§5` (MUST, documentation only). **Fixed.**
`docs/schema.md` named the module, `ARCHITECTURE.md` neither module nor function.
Fix: both name `store` in `modules/Probe.lua`, and that nothing touches the records at load.

**RTM-009. No recorded test run, so the README's Tests badge links to a missing file.** `automated-tests-§4` (MUST), `documentation-§1`. **Fixed.**
Fix: the run `docs/automated-tests/20261230-143756/` and its `RESULTS.md`.

**RTM-011. At a first login the skin picker is built in the login frame.** `performance-§13` (MUST: never stacked on the login). **Open, recorded.**
`addon:OnEnable` shows the picker at once on a profile that has not seen it. It happens once a profile, and since RTM-003 it loads no skin face in that frame.
Not fixed here: every addon of the collection opens its picker this way, `skinning-§3` asks for it at the first run, and a delay in one addon would only move that addon to the back of the shared queue. It wants one answer from LibKa0s or the standard.

## Info

**RTM-005. A row of the deviations register does not name its rule.** `documentation-§3`. **Fixed.**
The roster row described the roster where the rule belongs. It now says `clients-§2`.

**RTM-007. The exception for an addon with no HUD is not recorded.** `skinning-§9` (MUST, documentation only). **Fixed.**
Fix: a `skinning-§6` row in the register, with the command that shows it.

**RTM-008. The preview's opening is not timed in the game.** `performance-§13` (SHOULD). **Fixed in part, the rest open.**
Fixed: `D:OpenTimer` round the opening and a `timing` section in the diagnostics report.
Open: `D:WatchLongFrames(true)` is not turned on. The addon's work is measured by its three buckets, and the watch would name every long frame of the game, whoever made it, in a log people are asked to send. Turn it on if a report ever speaks of a hitch the buckets do not show.

**RTM-010. No smoke check reads the preview's title bar.** `standalone-windows` (MUST, documentation only). **Fixed.**
Fix: PREV-7, which reads the title, the close mark's tooltip and the `[TIMING]` line. Its result is blank.
