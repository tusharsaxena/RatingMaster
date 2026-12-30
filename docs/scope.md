# Scope — Ka0s Rating Master

## What it answers

Hover an item, and two questions are answered in its tooltip:

- **What does this give my character?** Its stats turned into health, crit, attack power and so on, for your
  class, level and talents.
- **What changes if I wear it?** The same results against what you wear in that slot.

The scaffold (RM-SCAF) ships the shell only: the settings, the slash commands, the launcher, test mode's
switch and the diagnostics report. RM-READ adds the item reader, RM-CONV the converter, RM-COMP the comparer,
RM-SCORE the upgrade figure and the kept answers, and RM-BLOCK the block under an item's text. RM-SET adds the
settings pages for it, and RM-PREV the live preview beside them.

## What it deliberately does not do

- **No window of its own to keep open.** The addon writes in the game's own tooltips. The live preview belongs to the
  settings and closes with them.
- **No guessing.** A number comes from the client, from Blizzard's own interface code, or from a published
  formula that is marked as an estimate. A result the client cannot answer is left out.
- **No secret values.** A 12.0 secret is never compared, added, joined or indexed.
- **No buffs, food or elixirs** in the numbers.
- **No editing of other addons' tooltip lines.** Pawn and the other Ka0s addons keep theirs.
- **No GPL code.** RatingBuster and StatLogic are GPL v2 and this addon is MIT, so nobody working on it opens
  their source.

## Clients

Retail and WoW Forever, from one codebase and one TOC (`## Interface: 120107, 16001`). Every client
difference goes through `core/Compat.lua` (clients-§3).
