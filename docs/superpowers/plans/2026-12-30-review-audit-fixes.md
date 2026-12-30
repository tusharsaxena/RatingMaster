# Review and audit fixes: plan

**Goal:** fix every finding of `docs/reviews/2026-12-30/` (F-001..F-008) and `docs/audits/2026-12-30-2/` (RTM-011..RTM-025).
**Designs:** `02_PROPOSED_CHANGES.md` of the review and `04_TECHNICAL_DESIGN.md` of the audit. This plan only orders them.
**Branch:** `feat/2026-12-30-review-audit`. Not merged without the owner's word. No version bump, tag, roster row or CurseForge change.

## How to resume

Git is the only state. An item is done when a commit on the branch whose subject starts with its id exists
(`git log --oneline master..HEAD`). One commit may carry several ids. Take the first item below with no commit.
Read a dirty tree before continuing it; never reset it.

## Order

| Step | Items | What | Main files |
|---|---|---|---|
| 1 | F-001, F-003 | Another player's change of specialization is ignored; the settings pages read you again while the addon is off | `modules/Context.lua`, `modules/Preview.lua` |
| 1 | F-004, F-005, F-006 | An effect with no words gives up; Pawn is given shared points once; a tooltip's owner is read under protection | `modules/Reader.lua`, `modules/Score.lua`, `core/CompatTooltip.lua` |
| 1 | F-008, RTM-014, RTM-016, RTM-018, RTM-019 | Two dead functions, the Pawn window hook while off, the preview's fade, OptionalDeps, `.pkgmeta` | |
| 2 | RTM-013 | Settings on the hover path come from `NS.Live` | `settings/Schema.lua`, readers |
| 2 | RTM-011, RTM-024 | The skin picker and the learning of the client's words wait for the idle moment after the login | `core/RatingMaster.lua`, `modules/ItemTip.lua` |
| 3 | RTM-012 | Debug lines for the core flow, and what is not traced on purpose | |
| 3 | F-002 | A test for each of the fourteen changes nobody noticed | `tests/` |
| 4 | F-007, RTM-015 | The disabled test | `tests/test_disabled.lua` |
| 5 | RTM-017, RTM-020, RTM-021, RTM-022 | Documents | `docs/` |
| 5 | RTM-025 | The quirks documents, by `/dev-copilot:wow-revendor-standards` | `docs/*-quirks.md` |
| 6 | RA-CHK | Independent check, full gate on both clients, test bundle, push | |

RTM-023 (issue labels) is done and has no commit.

## Rules for every item

- A test that is red without the fix, with a `-- red under:` note, comes in the same commit.
- Green on both clients, luacheck 0/0, no function above CCN 15, files under 1500 lines, CRLF.
- `docs/test-cases.md` and the README badge follow the test count at step 6, once.

## For the owner

- RTM-017: the *Documented deviations* row for the preview without the title bar's extra buttons.
- RTM-012: the *Not traced on purpose* list.
- The `skinning-§10` row that already says "for the owner to confirm".
