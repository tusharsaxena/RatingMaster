# Current state: Ka0s Rating Master, 2026-12-30

First audit of this repo. IDs use the prefix `RTM-` followed by three digits.

## How the run was made

- **Kind:** addon (a root TOC with `## Interface: 120107, 16001`), so the whole standard applies.
- **Tree:** `build/2026-12-30-rating-master` at `51cf25a`, clean when the audit began. Version 0.1.0, never released.
- **Standard:** v2.152.0, read from WowAddonStandards `master` at `cf7c751`: `AUDIT.md`, the index and the section files. The checkout there was on a feature branch at v2.153.0, which is not merged. Its one change, how long a recorded history is kept, does not reach an addon that records none.
- **One session did both halves.** The audit was made with leave to fix what is small and in this repo. Fixes are in `38ddcc0`, and `02_DEVIATIONS.md` marks each one. `03_EVIDENCE.md` quotes the tree before them.
- **RatingBuster and StatLogic** were not opened, by the hard rule in `CLAUDE.md`.

## Decisions read first

`docs/ARCHITECTURE.md` `## Documented deviations` held two rows. Both stand and neither is filed again:

- The addon has no row in the roster (`clients-§2`). The owner's order of 2026-12-30: not until they say so.
- Opening the skin picker does not start the live preview (`skinning-§10`). The lead's call, for the owner to confirm.

No GitHub issue was filed, as instructed.

## Section by section

| Area | What is there | Result |
|---|---|---|
| Layout, LOC cap | `core/`, `modules/`, `settings/`, `defaults/`, `locales/`; no authored file over 1000 lines | Compliant |
| TOC | Both interface numbers, standard and license fields, notes on load-bearing lines, own icon | Compliant |
| Libraries | LibKa0s v1.149.0, the tag on the `CLAUDE.md` provenance line; payload and test kit match it; 14 icons declared and shipped | Compliant |
| Shared subsystems | Debug console, options, slash, launcher, lifecycle, perf, schema, skin, stepper and tooltip block come from LibKa0s, each with a stub | Compliant |
| Disabled state | One latch with the `disabled` and `perf` holds; the ten steps are in `tests/test_disabled.lua`, most with the change that turns them red | Compliant |
| Slash | `/rtm` and `/ratingmaster`, 16 verbs; `/rm` is left to Range Master | Compliant |
| Saved data | One write seam, a migration runner, records of the probe beside it | RTM-006 |
| Settings panel | General, five feature pages, Profiles; no Keybindings tab, since no key is bound | RTM-002 |
| Windows | The live preview alone: docked to the settings, bare name, close mark, fade, clamped, layers through one table | RTM-010 |
| Skinning | Registered owner, both kit gates, console and preview declared as switch surfaces | RTM-007 |
| Performance | Harness wired; hovers, test mode and the report have budgets | RTM-001, RTM-003, RTM-008, RTM-011 |
| Client rules | Every client read goes through `NS.Compat`; secrets are checked first; no combat log, no secure frame | Compliant |
| Hooks | Two post-hooks on Blizzard functions, one script hook on Pawn's window; each read in the source of both clients | Compliant |
| Clients | One codebase, `WOW_PROJECT_*` in `core/Compat.lua` alone, a feature table in `docs/module-map.md`, both kit profiles green | Compliant but for the roster row above |
| Seed data | Stat words, talents and proficiencies name the table and the build they came from (`clients-§10`) | Compliant |
| Localization | enUS only, no orphan keys | RTM-004 |
| Docs | Tier 1 complete, Tier 2 all answered, both quirks blocks equal to the v2.152.0 catalogs | RTM-005, RTM-006, RTM-009 |
| README | H1, two badge rows, section order, Usage at 610 words | Compliant but for RTM-009's link |
| Line endings, lint, packaging | 0 strays, luacheck 0/0, no externals, every dev file ignored | Compliant |

## Checked and not filed

- **The live preview is not in `UISpecialFrames` and keeps no position.** Those rules are for an addon's main window. The preview is a child of the settings window: Escape closes that, the preview goes with it, and it is docked again each time.
- **`/rtm probe` has no budget scenario.** It owes none: its report is 11 lines and it walks no saved data. Measured once by hand on a made-up character with 150 talents it took 3 ms and about 880 client calls, under the 16 ms budget.
- **Settings pages drawn wholly by the library** (General, Item lines, Summary, Comparison, Profiles) owe no scenario either.
- **No settings coverage or test-mode pass** (`docs/settings/`, `docs/test-sim/`) has run. What they would find is theirs.

## Not checked, or checked only in part

- **In the client:** nothing. Every `Result:` line in `docs/smoke-tests.md` and in the two probe files is blank, and they are the owner's to fill. How the tooltip looks, taint in a fight and the frame times are all in there.
- **Retail's conversion functions** have never been read in the game (`docs/retail-probes.md`).
- **Settings words (options-ui-§21 to §35):** read for labels, tooltips and defaults, not the full vocabulary pass.
- **Roster columns:** launcher entries and picker preview have no row to be compared with.
