# Compat layer — Ka0s Rating Master

Every client call this addon makes outside LibKa0s's majors goes through `NS.Compat`
(`core/Compat.lua`, `core/CompatStats.lua`, `core/CompatPawn.lua`, `core/CompatTooltip.lua` and `core/CompatCompare.lua`, compat).

## The rules

- Globals are read bare at call time, never cached at file load.
- A value that may be a 12.0 secret is checked with `NS.Compat.IsSecret` and never compared, added, joined
  or indexed.
- A missing API answers its documented absent value and never raises.
- `core/Compat.lua` is the one file that reads a `WOW_PROJECT_*` constant; every other file asks
  `NS.Compat` (clients-§3).

## The members

| Member | Answers | Source |
|---|---|---|
| `IsForever`, `IsRetail`, `ClientKey`, `ForClient` | the client | LibKa0s-Compat-1.0, with a stub |
| `IsSecret(value)` | whether the value is a 12.0 secret | LibKa0s-Compat-1.0, else `issecretvalue` |
| `Try(site, fn, ...)` | `pcall`'s answer; an error also gets a `[Compat]` line naming `site`, once, while logging is on ([debug.md](debug.md)) | this addon |
| `InCombatLockdown` | the combat lockdown | the client; no when the API is absent |

## The stat, item and tooltip reads (`core/CompatStats.lua`)

| Member | Answers |
|---|---|
| `Resolve(name)` | a global by dotted name, or nil |
| `Call(name, ...)` | `"ok"` and the packed returns, `"absent"`, or `"error"` and the message |
| `GlobalNames(prefixes)` | every global name with one of the prefixes; for typed commands only |
| `OnTooltipItem(fn)` | whether `fn(tooltip, data)` is now called after a tooltip is filled with an item |

A return of these four may be secret, and none of them looks at one. What the client really answers is measured by
`/rtm probe` ([forever-probes.md](forever-probes.md), [retail-probes.md](retail-probes.md)).

## What an item gives (`core/CompatStats.lua`)

These guard every value themselves, so what they return is plain.

| Member | Answers |
|---|---|
| `ItemFacts(link)` | the name, quality, equip location, class, subclass and set id, or nil and `"pending"` or `"secret"` |
| `ItemStats(link)` | `C_Item.GetItemStats`' plain numbers by key, or nil |
| `ItemLines(link)` | the item's tooltip lines: text, right text, kind, whether the client grayed it, and whether it names classes or races you are not; or nil and why |
| `QualityColors()` | the client's table of quality colors, or nil; a new table when the player changes a color |
| `QualityColor(quality)` | the client's color of a quality, or nil |
| `SettleStat(sum, most, own, added)` | one amount out of `GetItemStats`' and the printed one |
| `UseSpell(link)` | the spell an item casts when you use it, or nil |
| `StatsMayHoldEnchants()` | whether `GetItemStats`' numbers could have an enchant's in them: no on either client |
| `SpellText(spell)` | a spell's description in the player's language, or nil and `"pending"` while the client fetches it |

## Your character (`core/CompatStats.lua`)

These guard every value themselves too.

| Member | Answers |
|---|---|
| `Read(kind, index, name, ...)` | one return of a client function if it is plain and of that type; nil and `"secret"` when hidden; nil when absent |
| `WornLink(slot)` | the link worn in a slot, or nil and why |
| `WeaponKind(link)` | the item's class and subclass |
| `Uniqueness(link)` | the item id, whether you may wear one alone, and its limited category and how many of it; nothing for a sample item |
| `TalentRanks()` | the ranks of each talent you have points in, by spell, or nil |

## Pawn and your build (`core/CompatPawn.lua`)

Pawn is an optional addon under a license that allows no copying: its public functions are called, under `pcall`. Your
scale, tree and role come from LibKa0s-Verdict-1.0's reads.

| Member | Answers |
|---|---|
| `TalentTree()` | WoW Forever's talent tree with the most of your points; nil on a tie or with none |
| `PlayedRole()` | the role you play, or nil |
| `PawnLoaded()`, `PawnReady()` | whether Pawn is here, and whether it has started up |
| `PawnScale(who, link)` | the name of the Pawn scale your items are valued on, or nil |
| `PawnValue(link, scale)` | the item's value with its enchant and gems, or nil |
| `PawnWorth(stats, scale)` | what points by Pawn's own names are worth on a scale, or nil |
| `OnPawnWindowClosed(fn)` | whether `fn` is now called when Pawn's window closes |

`PawnGetItemData` fills a hidden tooltip of its own, and item callbacks run on that one too. A tooltip callback that
reaches it must guard against meeting itself.

## The tooltip itself (`core/CompatTooltip.lua`)

| Member | Answers |
|---|---|
| `TooltipLink(data)` | the full link of the item a tooltip was filled with, by its guid, else its hyperlink; nil when hidden |
| `TooltipGuid(data)` | which one of your items the tooltip is of; nil when it is none, or hidden |
| `WornGuid(slot)` | the same of what you wear there, by `C_Item.GetItemGUID`, else the item tooltip's data |
| `ShownLink(tip)` | the link of the item on show; nil while the tooltip is hidden |
| `LineOf(fontString)` | the text of one line; nil when it is hidden |
| `RefillsItself(tip)` | whether the tooltip's owner has an `UpdateTooltip`, which the client calls about five times a second |
| `HookFilled(tip, fn)` | whether `fn(tip, pieces)` could be put after every fill of the client's, its callbacks done; `pieces` when the owner builds the tooltip bit by bit |
| `RefreshTooltip(tip)` | whether the client could be asked to fill it again; out of combat only |
| `ModifierDown(key)` | whether `shift`, `ctrl` or `alt` is held |
| `GroupDigits(n)` | a whole number in the client's grouping |
| `TooltipTextSize()` | the size of the tooltip's text; 12 when it cannot be told |
| `EllesmereColors()` | whether EllesmereUI colors the stats on item lines now: its Simplified Stats say `colors` is `true`. No without that addon, and on any other answer or an error |
| `FrameSize(region)` | the width and height of a frame of our own; nil when it cannot be told. Never asked of a tooltip of the game's |
| `RoomBeside(window)` | the room on the screen at a window's left and right, in its units, or nil |

## The game's own comparison (`core/CompatCompare.lua`)

| Member | Answers |
|---|---|
| `HookComparison(fn)` | whether `fn(manager, primary)` now runs after the game writes a worn item's tooltip |
| `ComparedOn(manager, primary)` | the tooltip of the item compared and the worn item's beside it; nil when either is hidden |
| `ComparisonLines(manager, primary, afresh)` | the changes the game wrote there; nil when any is hidden. Kept for the same comparison |
| `IsComparisonHeader(text)` | whether it is one of the game's two "If you replace ..." lines |
| `IsSwapHint(text)` | whether it is one of the game's four lines about the key that cycles items |

## What is assumed

Everything assumed about `GetItemStats` is in `ItemStats` and `SettleStat`: that its keys are `ITEM_MOD_*` and
`RESISTANCE*_NAME`, that two keys can name one amount, and that it may or may not include the enchant. The printed
lines settle the last two item by item. An answer from P-ITEM1 or P-ITEM2 changes one of these functions.

How the game writes its own comparison is at the top of `core/CompatCompare.lua`, read in Blizzard's source and not yet
checked in the game. If it is wrong, those lines stay.
