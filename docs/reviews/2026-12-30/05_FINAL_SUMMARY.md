# Final summary (draft) — 2026-12-30

**Nothing here has been applied yet.** It is written as if every change were in and every check had passed. Confirm it against the commits
before use.

## Headline

A full review of Rating Master found no serious defect. The fixes stop a group member's change of specialization from costing you your
kept answers, keep the settings pages right while the addon is off, and close three rare gaps in reading items, valuing use effects
with Pawn and reading a tooltip's owner. The tests now notice twelve kinds of breakage they used to miss.

## Counts

Critical fixed: 0, High fixed: 0, Medium fixed: 2, Low fixed: 6. None deferred.

## By theme

| Theme | What changed | Why | Findings and changes | Files |
|---|---|---|---|---|
| Your character | Only your own change of specialization counts; while the addon is off your build is read when asked for | Needless work in groups; the wrong build on the settings pages | F-001, F-003; C-001, C-003 | `modules/Context.lua`, `modules/Preview.lua` |
| Reading | An effect whose words never come is listed as not counted; a tooltip's owner is read under `pcall` | An item without any text; a possible error on Shift | F-004, F-006; C-004, C-006 | `modules/Reader.lua`, `core/CompatTooltip.lua` |
| Pawn | Points two effects share go to Pawn once | A figure too high or too low | F-005; C-005 | `modules/Score.lua` |
| Tests and cleanup | New tests, a corrected exception, two unused exports gone | Breakage nobody would see | F-002, F-007, F-008; C-002, C-007, C-008 | `tests/`, `settings/Schema.lua`, `core/SkinSetup.lua` |

## What players can see

No new or changed command, setting or default. An item with an empty effect line now gets its block.

## Saved variables

No change to the shape and no migration.

## Dependencies

None.

## Test movement

433 cases before (432 passed and 1 skipped beside LibKa0s). After: fill in from `docs/test-cases.md`, with the README badge.

## Follow-ups

- Whether items with a lasting empty "Equip:" line, or tooltips owned by a forbidden frame, exist in the game was not checked.
- An effect with more attack power than ranged attack power still cannot be told to Pawn exactly.

## Evidence

`03_SMOKE_TESTS.md`, its table still to be filled in, and the commit range, to be added.

## Commit message

```
Rating Master: fixes from the 2026-12-30 review

Another player's change of specialization no longer drops your kept
answers, the settings pages know your build while the addon is off, and
an effect without words no longer hides an item. Pawn is given each
point of a use effect once. Tests cover what the suite did not notice.

F-001 to F-008, docs/reviews/2026-12-30/
```
