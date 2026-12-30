# Schema — Ka0s Rating Master

`RatingMasterDB` (AceDB-3.0) and `RatingMasterPerfDB` (LibKa0s-Perf-1.0's captures). Every default lives in
`defaults/Profile.lua`; every write goes through `NS.SetByPath` (`settings/Schema.lua`).

## Profile

| Path | Default | Written by |
|---|---|---|
| `enabled` | `true` | the Enable row, `/rtm enable` and `/rtm disable`, the launcher's Enabled entry |
| `visibility` | `"always"` | the General visibility row (`always`, `inCombat`, `outOfCombat`, `never`) |
| `general.fade`, `general.fadeIn`, `general.fadeOut` | `true`, `0.2`, `0.2` | the Window tab |
| `general.toolScale` | `1` | the Window tab's tool-window size |
| `upgrade.source` | `"auto"` | nothing yet: `auto`, `pawn`, `weights` or `off` |
| `upgrade.weights` | `{}` | nothing yet: `{ [build] = { [weight] = n } }`, the build being `MAGE:63` (specialization), `MAGE:2` (talent tree) or `MAGE`; written whole, never in place |
| `skin.*` | the library's per-client default | the Skin tab and the first-run picker |

## Session-only state

`NS.State.debug` and `NS.State.testMode` (`core/State.lua`), never saved.

## Global

| Path | Default | Notes |
|---|---|---|
| `schemaVersion` | `0` | raised by the migration runner to `NS.SCHEMA_VERSION` (1) |
| `probe.main`, `probe.shift`, `probe.combat` | absent | `/rtm probe` records, five each, newest last (`modules/Probe.lua`); no reset touches them |
| `minimap.hide` | `false` | LibDBIcon's own table; the Minimap button row shows it inverted (launcher-§3) |

## Migrations

`core/Database.lua` runs every step above the stored version, in order, once. Version 1 is a no-op
that stamps a fresh store.
