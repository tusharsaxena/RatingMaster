# Debug — Ka0s Rating Master

## The console

LibKa0s-DebugLog-1.0's console (`core/DebugLogSetup.lua`). `/rtm debug` toggles the window;
`/rtm debug on` and `/rtm debug off` turn logging on and off. The flag is session-only
(`NS.State.debug`, off at every login and `/reload`, never saved) and independent of the window.
Lines are tag-first: `[Set]` (the write seam), `[Test]` (test mode), `[Init]` (start-up), `[Migrate]`, `[Bus]`, plus the library's own `[Cmd]`, `[Cfg]`,
`[Launcher]` and `[Lifecycle]` lines.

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
  found and hidden since the login. More found than hidden means they did not read as expected.
- **skin**: the skin engine's version and the stored and applied choice.
- **timing**: how often the live preview was opened, and how long the first, the last and the longest took. The settings
  window's own opening is in it. With logging on each one also writes a `[TIMING]` line as it happens.
- **rejected**: any event the client refused to register.

The library caps the report's lines and wraps each section in a `pcall`, so a section that raises
says so and the rest still print.

## What it does not read or call

The report reads state only. It registers nothing, arms no timer, takes no hold, starts no load and
never prints a secret value.
