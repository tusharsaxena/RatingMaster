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
| `upgrade.source` | `"auto"` | the Upgrade figure page: `auto`, `pawn`, `weights` or `off` |
| `upgrade.useEffects` | `true` | the Upgrade figure page: whether a use effect counts, spread over its cooldown |
| `upgrade.weights` | `{}` | the My weights tab (Upgrade figure): `{ [build] = { [weight] = n } }`, the build being `MAGE:63` (specialization), `MAGE:2` (talent tree) or `MAGE`; written whole, never in place. On WoW Forever a tree without an entry has the class's, and `false` says it wants none (`StatLists.Yours`) |
| `lines.enabled` | `true` | the Item lines page: whether an item's own lines get text |
| `colors.own`, `colors.gives`, `colors.summary` | `true` | the Stat colors page: whether the names of stats are in color on an item's own lines, in the text added there, and in the block |
| `colors.source` | `"ratingmaster"` | the Stat colors page and the first-time question: whose colors the item's own lines have, `ratingmaster` or `ellesmere`; the second counts only while EllesmereUI's Color Stats is on |
| `colors.amounts` | `"signed"` | the Stat colors page: the amount on a short line, `signed` (green, red or white) or `game` (left alone) |
| `colors.asked` | `false` | the first-time question: whether this profile was asked who colors the stats; no control |
| `colors.bright.<stat>`, `colors.dim.<stat>` | `defaults/StatPalette.lua` | the Stat colors page: `{ r, g, b, 1 }` by catalog key, for every stat of either client; offered where the client has the stat |
| `compare.hideGame` | `true` | the Comparison page: whether the game's own changes are taken off the worn items' tooltips; no effect while `summary.enabled` is off |
| `summary.enabled` | `true` | the Summary page: whether the block is drawn |
| `summary.layout`, `summary.show` | `"table"`, `"both"` | the Summary page: `table`, `bars` or `gain`; `both`, `change` or `total` |
| `summary.detail` | `"shift"` | the Summary page: `shift`, `ctrl`, `alt` or `always`; for the block and the text on item lines |
| `summary.decimals` | `2` | the Summary page: of a percentage, on the item's lines too |
| `summary.heading`, `summary.badge`, `summary.estimates`, `summary.uncounted` | `true` | the Summary page: the addon's name, the upgrade figure, the `~`, the list of what was not counted |
| `summary.hideUnchanged`, `summary.worn` | `false` | the Summary and the Comparison page: leave out stats that stay; show the totals of an item you wear |
| `stats.lists` | `{}` | the Stats page: `{ [build] = { { key, when }, ... } }`, `when` being `always`, `shift` or `never`; written whole, never in place. A build without one has `defaults/StatLists.lua`'s; the class's own and `false` as for `upgrade.weights` |
| `skin.*` | the library's per-client default | the Skin tab and the first-run picker |

## Session-only state

`NS.State.debug` and `NS.State.testMode` (`core/State.lua`), never saved.

## Global

| Path | Default | Notes |
|---|---|---|
| `schemaVersion` | `0` | raised by the migration runner to `NS.SCHEMA_VERSION` (1) |
| `probe.main`, `probe.shift`, `probe.combat` | absent | `/rtm probe` records, five each, newest last; written by `store` in `modules/Probe.lua` alone, and no reset touches them |
| `minimap.hide` | `false` | LibDBIcon's own table; the Minimap button row shows it inverted (launcher-§3) |

## Migrations

`core/Database.lua` runs every step above the stored version, in order, once. Version 1 is a no-op
that stamps a fresh store.
