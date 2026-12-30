# Scope — Ka0s Rating Master

## What it answers

Hover an item, and two questions are answered in its tooltip:

- **What does this give my character?** Its stats turned into health, crit, attack power and so on, for your
  class, level and talents.
- **What changes if I wear it?** The same results against what you wear in that slot.

The answers stand on the item's own lines, after each stat, and in a block under the item's text. Seven settings
pages choose what is shown, with a live preview beside them ([settings-panel.md](settings-panel.md)).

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

## Left for later

Buffs you choose to assume, a warning at a hit cap, filling empty sockets, a window of its own, and leaving enchants and
gems out of the comparison. The last one waits for the probe to show they can be taken out reliably (P-ITEM2).

## Clients

Retail and WoW Forever, from one codebase and one TOC (`## Interface: 120107, 16001`). Every client
difference goes through `core/Compat.lua` (clients-§3).
