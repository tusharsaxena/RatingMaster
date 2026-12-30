# Execution plan: Ka0s Rating Master, 2026-12-30

Every step ends on the green gate: both suite profiles at 0 failed and luacheck at 0/0.

## Done with this audit

- [x] RTM-001 to RTM-007 and RTM-010, and the timer and report section of RTM-008 (`38ddcc0`)
- [x] RTM-009: the first recorded run (`docs/automated-tests/20261230-143756/`)

## Owner decisions

- [ ] RTM-011: ask for one of the three ways in `04_TECHNICAL_DESIGN.md`. The first needs a LibKa0s issue; none was filed.
- [ ] The two older rows of the register: the roster row, and the skin picker leaving the preview closed.

## Only if it is ever needed

- [ ] RTM-008: turn on the long-frame watch when a report speaks of a hitch the buckets do not show.

## Before the first release

- [ ] Owner: the smoke tests, on both clients, and the two probe files.
- [ ] Add the roster row in WowAddonStandards once the owner says so, and retire the `clients-§2` row here.
- [ ] Run the suite beside a LibKa0s checkout, so that the vendor cases compare, and record a release run.
