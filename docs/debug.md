# Debug — Ka0s Rating Master

## The console

LibKa0s-DebugLog-1.0's console (`core/DebugLogSetup.lua`). `/rtm debug` toggles the window;
`/rtm debug on` and `/rtm debug off` turn logging on and off. The flag is session-only
(`NS.State.debug`, off at every login and `/reload`, never saved) and independent of the window.
Lines are tag-first: `[Set]` (the write seam), `[Test]` (test mode), `[Init]` (start-up), `[Migrate]`, `[Bus]`, plus the library's own `[Cmd]`, `[Cfg]`,
`[Launcher]` and `[Lifecycle]` lines.

### The core flow

A tooltip is filled about five times a second, so these are written only when they say something else than the last line of
their kind (`NS.DebugChanged`). With logging off nothing is built for them. A hidden value is named and never shown.

| Tag | Where | What it says |
|---|---|---|
| `[Tip]` | `modules/ItemTip.lua` | why the item tooltip or a chat link's has no block: the item or one you wear is still loading, the game hides a value, it is not something you wear, your class can never use it, you wear it and the block is off for that, the block is switched off, General visibility hides it, the block and the text on the lines are both off, the tooltip may not be written on or does not say which item it shows. A block that is drawn makes the same reason news again. And of an item still loading: that it is no longer waited for, that it was given up after ten tries, or that it is not asked for in combat |
| `[Char]` | `modules/Context.lua` | your class and specialization or tree, your level, and whether some of it could not be read yet |
| `[Score]` | `modules/Score.lua` | where the upgrade figure comes from (Pawn, your own weights, nothing, or nothing yet while Pawn starts up) and what the setting asks for. The live preview's samples write none |
| `[Compare]` | `modules/TipCompare.lua` | the game's own changes were found under a worn item and left there: no blank line above them, the client did not say what they are, or they do not read as it answered. Kept apart for the first and the second worn item |
| `[Init]` | `modules/ItemTip.lua` | whether Pawn and RatingBuster are loaded. Said at the start and held until logging is turned on (`NS.DebugAtEnable`) |
| `[Compat]` | `core/Compat*.lua` | an error caught in a call to the game or to Pawn: what was called and what it said, once for each distinct error (`Compat.Try`) |

## Not traced on purpose

| Element | Why | Ruled |
|---|---|---|
| Each hover that drew its block | it would be a line for every item you point at; the diagnostics report counts them | 2026-12-30 (owner's ruling) |
| Each step of learning the client's words | a few rows a frame for some seconds after the login, all alike | 2026-12-30 (owner's ruling) |
| The live preview's redraws | the result is on the screen, and a change of a setting has its `[Set]` line | 2026-12-30 (owner's ruling) |

## The diagnostics report

`/rtm diagnostics` and `/rtm debug diagnostics` are the same report (debug-logging-§14). Each run
**appends** to the console, between a start and an end marker carrying the full brand, and turns debug
logging on for the session so the lines after it are caught too. The console opens on the report.

The sections, in order:

- **identity**: the stored and code schema versions, the profile, `enabled`, the stood-down state and
  the holds.
- **settings**: every setting that differs from its default, plus `enabled` and the skin always.
- **state**: test mode, and whether tooltips may get this addon's text now (`mayShow`); while stood down,
  one line saying the runtime state was released and nothing else read.
- **integrations**: the client and the launcher (registered, shown).
- **figure**: where the upgrade figure is told to come from, your build and how many weights it has, and Pawn (loaded, ready).
- **tooltip**: whether the item tooltip hook is on, how many blocks it has drawn and how many item lines it has written since the login, and the block's layout,
  figures and key. On the game's own changes: whether they are to be hidden, whether the hook is on, and how often they were
  found and hidden since the login. More found than hidden means they did not read as expected. On the stats' colors: who
  colors the item's own lines, whether EllesmereUI's Color Stats is on, and the three switches.
- **skin**: the skin engine's version and the stored and applied choice.
- **timing**: how often the live preview was opened, and how long the first, the last and the longest took. The settings
  window's own opening is in it. With logging on each one also writes a `[TIMING]` line as it happens.
- **rejected**: any event the client refused to register.

The library caps the report's lines and wraps each section in a `pcall`, so a section that raises
says so and the rest still print.

## What it does not read or call

The report reads state only. It registers nothing, arms no timer, takes no hold, starts no load and
never prints a secret value.
