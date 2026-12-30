# Smoke tests — Ka0s Rating Master

The in-client checks the headless suite cannot make. Run them on a clean `/reload`, with debug logging off
unless a check says to turn it on (`/rtm debug on`). Record each result on its `Result:` line with the date,
the client build and pass or fail (and what was seen when it failed). IDs are `<THEME>-<n>`: a new check
takes the next free number in its theme, and a retired number is never reused. These checks are the owner's
to run; an agent never marks one passed.

Each check names its client after its title. `Client: both.` means run it on Retail and on WoW Forever and
record each on its own `Result:` line.

## Index

| ID range | Theme | What it covers |
|---|---|---|
| INSTALL-1..2 | [Install](#install) | Load, reload, the logo, the first-run skin picker |
| SLASH-1..3 | [Slash](#slash) | `/rtm` and `/ratingmaster`, `/rm` left to Range Master, `/rtm probe` |
| PANEL-1..3 | [Settings panel](#settings-panel) | The seven pages, Master controls, Reset all settings |
| STATE-1..2 | [State](#state) | Off and on again, test mode and combat |
| LAUNCH-1 | [Launcher](#launcher) | The minimap button and its menu |
| SKIN-1 | [Skin](#skin) | The skin on the settings and the debug console |
| DIAG-1 | [Diagnostics](#diagnostics) | The report |
| DEGRADED-1 | [Degraded](#degraded) | An install without LibKa0s |
| LOC-1 | [Non-English client](#non-english-client) | What a deDE or frFR client changes |

## Install

**INSTALL-1. Load and reload.** Client: both. Log in with only Rating Master and a bug catcher enabled, then
`/reload` → no Lua error either time; the AddOns list shows **Ka0s Rating Master**, version 0.1.0, not marked
out of date, with the shield logo.

- Result (Retail):
- Result (WoW Forever):

**INSTALL-2. The first-run skin picker.** Client: both. On a profile that never ran the addon, log in → the
skin picker opens. Close it and `/reload` → it does not open again.

- Result (Retail):
- Result (WoW Forever):

## Slash

**SLASH-1. The two commands.** Client: both. Type `/rtm help`, then `/ratingmaster help` → the same list, each
line starting with a cyan `[RTM]`. Type `/rtm` alone → the settings open.

- Result (Retail):
- Result (WoW Forever):

**SLASH-2. `/rm` stays Range Master's.** Client: both. With Ka0s Range Master enabled too, type `/rm` → Range
Master answers. With it disabled, type `/rm` → Rating Master does not answer.

- Result (Retail):
- Result (WoW Forever):

**SLASH-3. The probe.** Client: both. Follow the steps at the top of [forever-probes.md](forever-probes.md) or
[retail-probes.md](retail-probes.md) → every step prints the line it names, with no Lua error.

- Result (Retail):
- Result (WoW Forever):

## Settings panel

**PANEL-1. The seven pages.** Client: both. Open the settings → under Ka0s Rating Master: General, Item lines,
Summary, Stats, Comparison, Upgrade figure, Profiles, in that order. Open each of the middle five → one
sentence about the page, and one saying there is nothing to set yet.

- Result (Retail):
- Result (WoW Forever):

**PANEL-2. Master controls.** Client: both. General → Master controls has Enable, General visibility, Minimap
button, Test mode, Debug console and Reset all settings, and no scale, opacity, lock or Reset position. The
tabs are Master controls, Window and Skin.

- Result (Retail):
- Result (WoW Forever):

**PANEL-3. Reset all settings.** Client: both. Set General visibility to Never, press Reset all settings and
confirm → it reads Always again.

- Result (Retail):
- Result (WoW Forever):

## State

**STATE-1. Off and on again.** Client: both. `/rtm disable`, then `/rtm test` → one line saying the addon is off
and how to turn it on. `/rtm enable`, then `/rtm test` → it answers.

- Result (Retail):
- Result (WoW Forever):

**STATE-2. Test mode and combat.** Client: both. Turn test mode on and enter combat → the Test mode checkbox is
unticked afterwards. In combat, `/rtm test` → "Test mode cannot start in combat."

- Result (Retail):
- Result (WoW Forever):

## Launcher

**LAUNCH-1. The minimap button.** Client: both. Left-click → the settings open. Right-click → a menu with Enabled
and Test mode as its two checkboxes, each doing what it says. Untick Minimap button in the settings → it goes.

- Result (Retail):
- Result (WoW Forever):

## Skin

**SKIN-1. The skin.** Client: both. `/rtm skin`, pick another skin with the debug console open → the console
changes at once. Untick Ignore settings panel → the settings pages wear it too.

- Result (Retail):
- Result (WoW Forever):

## Diagnostics

**DIAG-1. The report.** Client: both. `/rtm diagnostics` → the debug console opens on a report between a start and
an end marker, with the right client on its `client=` line, and Copy holds all of it.

- Result (Retail):
- Result (WoW Forever):

## Degraded

**DEGRADED-1. Without LibKa0s.** Client: both. Rename `libs/LibKa0s` and log in → no Lua error, and `/rtm version`
answers after one line saying the library is missing. Put the folder back.

- Result (Retail):
- Result (WoW Forever):

## Non-English client

**LOC-1. A deDE or frFR client.** Client: both. Nothing this build does reads a localized game string, and its own
strings are English through `NS.L`. `/reload`, run `/rtm help` and `/rtm diagnostics` → English text, no Lua error,
and no stray `%s` or `%d`.

- Result (Retail):
- Result (WoW Forever):

## Pending sign-off

Every check above is waiting for its first run.
