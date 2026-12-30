# Current state: Ka0s Rating Master, second audit of 2026-12-30

Audited: the working tree at `fa1ed47`, branch `feat/2026-12-30-review-audit`, clean at the start.
Standard: **v2.153.0 (2026-12-30)**, fetched from GitHub at `master` with curl. The sibling checkout was not used: it
stood on another branch, one commit away from the published `master`.
Kind: addon. Clients: Retail and WoW Forever, declared in the addon because the roster row waits for the owner
(register row `clients-§2`). The earlier bundle of the day, `docs/audits/2026-12-30/`, measured v2.152.0 and is frozen.

## By section

| Section | What is there | Verdict |
|---|---|---|
| layout, toc-file | One TOC, `## Interface: 120107, 16001`, fields in order, load-bearing lines annotated. No file over 1000 lines (largest 687) | Compliant, but for Pawn missing in `## OptionalDeps` (RTM-018) |
| library-stack | LibKa0s v1.149.0 whole, with declared icons and `forever: no`. Each module behind a setup file with a stub, held by `tests/test_surface_parity.lua` | Compliant |
| architecture, savedvariables | One write seam, `NS.SetByPath`. Two globals, `schemaVersion = 0`, a runner. The addon records no history, so the 90-day retention rule does not apply | Compliant |
| compat, clients | Client calls in five `core/Compat*.lua` files. The client is asked through `NS.Compat`. Both kit profiles run | Compliant; one member undocumented (RTM-021) |
| slash-commands | 16 verbs on the library's dispatcher. One latch with two holds, a real teardown | Compliant at run time but for one ungated hook (RTM-014); suite gaps (RTM-015) |
| options-ui | Library-drawn pages, Window and Skin tabs, a fixed-by-design register | Compliant, but for settings read at each tooltip fill (RTM-013). No settings bundle yet: a coverage item, not a finding |
| standalone-windows, frame-layering | One window, the live preview. Fades through the library, layers from one table, bare name in the title | RTM-016, RTM-017 |
| preview-mode | Test mode with a strip, ended by combat and by the stand-down | Compliant |
| skinning | Adopted; two register rows | Compliant; the `skinning-§10` row waits for the owner's yes |
| launcher | Library launcher; left-click opens settings, right-click the menu, both live while disabled | Compliant |
| debug-logging | Library console, report with a timing section | RTM-012 |
| performance | Three buckets, 15 budget checks | RTM-011, RTM-024 |
| events-frames-taint | One tooltip callback, two `hooksecurefunc`s, no secure frame | Compliant |
| testing, automated-tests, lint | Green on both clients; the newest recorded run shows no drift | Compliant |
| documentation | All Tier 1 documents, all triggers answered, every page in the map once, hub 183 lines | RTM-020, RTM-021, RTM-022, RTM-025 |
| packaging | `.pkgmeta` | RTM-019 |
| line-endings | CRLF pin, shebang exceptions, 0 files disagree | Compliant |
| public-api | None published | Not applicable |

## The disabled state

A real stand-down, not a draw gate. `NS.StandDown` (`core/RatingMaster.lua:144-152`) ends test mode, runs each module's
own step, hides the skin picker, then drops every event, timer and message. The tooltip callback is unhooked
(`modules/ItemTip.lua:264`) and the stepper canceled (`modules/ItemTip.lua:262`). No SavedVariables write from a game
event was found. Of the hooks that cannot be undone, all ask first but one (RTM-014).

## The vendored library

`CLAUDE.md:52` names v1.149.0. The newest tag is v1.150.0. It changes `ForeverDBCreatures.lua`, which this addon prunes,
and one line each in two test-kit files (a member name in a list, and the kit's revision number, 83 to 84). **Nothing in it binds this addon.**

## Not run

- The two vendor-sync cases of the suite: skipped, because LibKa0s is not beside this worktree. The same comparison was
  made by hand against the tag (`03_EVIDENCE.md`).
- All in-client smoke tests. They are the owner's.
