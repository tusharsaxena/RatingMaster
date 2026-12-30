# Execution plan — 2026-12-30

## Milestones

| Milestone | Tasks | Done when |
|---|---|---|
| M1 Fixes, each with its test | T1 to T5 | Lint clean, tests green on both clients, perf 0 over |
| M2 Tests | T6, T7 | Each change in the F-002 table fails a test; "disabled 5" passes with the settings window closed first |
| M3 Record | T8 | `docs/test-cases.md`, badge and `docs/data-flow.md` match the code |

No upstream milestone: no finding is in vendored code.

## Tasks

| Task | Role | Change | Files |
|---|---|---|---|
| T1 | fixer | C-001, C-003 | `modules/Context.lua`, `modules/Preview.lua`, `tests/test_context.lua`, `tests/test_preview.lua`, `docs/data-flow.md` |
| T2 | fixer | C-004 | `modules/Reader.lua`, `tests/test_reader.lua` |
| T3 | fixer | C-005 | `modules/Score.lua`, `tests/test_score.lua` |
| T4 | fixer | C-006 | `core/CompatTooltip.lua`, `tests/test_compat.lua` |
| T5 | fixer | C-008 | `settings/Schema.lua`, `core/SkinSetup.lua` |
| T6 | test author | C-007 | `tests/test_disabled.lua` |
| T7 | test author | C-002 | `tests/test_item_tip.lua`, `test_reader.lua`, `test_settings.lua`, `test_pages.lua`, `test_tip_compare.lua`, `test_score.lua` or `test_compat.lua` |
| T8 | docs | all | `docs/test-cases.md`, `README.md` |

## What can run side by side

- T1 to T6 touch different files and can run in parallel.
- T7 shares `tests/test_reader.lua` with T2, and `test_score.lua` or `test_compat.lua` with T3 or T4: do it after them.
- T8 comes last.
- The standards audit of the same day may change the same files. Merge its list with this one before starting.

## Checkpoints

1. After M1: both client runs and perf.
2. After M2: repeat the F-002 table in a copy.
3. After M3: the owner's in-client checks, then the merge on their word.

## Commits

One per task, for example:

- `RV-01: another player's change of specialization is not yours`
- `RV-02: an effect without words is listed in the end`
- `RV-03: Pawn is given each point of a use effect once`
- `RV-04: a tooltip's owner is read under pcall`
- `RV-05: two exports nobody calls are gone`
- `RV-06: the disabled test leaves the settings window out`
- `RV-07: tests for what the suite did not notice`
- `RV-08: the test inventory and the badge`
