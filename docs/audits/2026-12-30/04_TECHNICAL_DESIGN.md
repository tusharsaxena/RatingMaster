# Technical design: Ka0s Rating Master, 2026-12-30

IDs are those of `02_DEVIATIONS.md`. Nine findings were closed in the same session, and how is in that file. What follows is
what they leave behind, and the two that are open.

## What the fixes leave to know

- **RTM-001.** `tests/perf_settings.lua` runs on an addon of its own, so its figures move with no other scenario's. The rows past the first 16 stop by the real clock, so their number of steps varies on WoW Forever and has no ceiling; the widgets and the bytes do. A new stat that takes a weight adds a slider, and the ceiling moves in the same commit.
- **RTM-003.** The library's idle queue is one frame for every addon and waits for the first `PLAYER_ENTERING_WORLD`. A suite that counts registrations has to fire that event first, as `tests/test_disabled.lua` `bringUp` does.
- **RTM-004.** A new pattern with a character outside the fonts needs the `glyph: data` comment on its line. A string that is drawn needs another character.

## RTM-011: the picker in the login frame

Three ways, none of them this addon's to choose:

1. LibKa0s queues a first-run picker itself: a new `firstRun` field on the picker's spec would show it from the idle queue. Every addon then changes one line. The best one.
2. The addon calls it through `Stepper.WhenIdle("RatingMaster.skinPicker", NS.MaybeShowSkinPicker)`. `MaybeShowSkinPicker` checks for itself that the addon is up and no fight is on, so a late call is safe. With several new addons at once this one's picker would then come some seconds after the others'.
3. The standard says that a first-run picker is asked for by `skinning-§3` and is no stacked build.

## RTM-008: the long-frame watch

One line after the console is made, `NS.DebugLog:WatchLongFrames(true)`. It runs a frame script only while logging is on.
It needs a `D:TimingNote` in the hover path to be worth reading, and that path makes no garbage today and should not start to.
