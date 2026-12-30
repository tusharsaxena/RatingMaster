# Compat layer — Ka0s Rating Master

Every client call this addon makes outside LibKa0s's majors goes through `NS.Compat`
(`core/Compat.lua` and `core/CompatStats.lua`, compat).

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

These four guard every value themselves, so what they return is plain.

| Member | Answers |
|---|---|
| `ItemFacts(link)` | the equip location, class, subclass and set id, or nil and `"pending"` or `"secret"` |
| `ItemStats(link)` | `C_Item.GetItemStats`' plain numbers by key, or nil |
| `ItemLines(link)` | the item's tooltip lines: text, right text, kind, whether the client grayed it, and whether it names classes or races you are not; or nil and why |
| `SettleStat(sum, most, own, added)` | one amount out of `GetItemStats`' and the printed one |

## Your character (`core/CompatStats.lua`)

These guard every value themselves too.

| Member | Answers |
|---|---|
| `Read(kind, index, name, ...)` | one return of a client function if it is plain and of that type; nil and `"secret"` when hidden; nil when absent |
| `WornLink(slot)` | the link worn in a slot, or nil and why |
| `WeaponKind(link)` | the item's class and subclass |
| `Uniqueness(link)` | the item id, whether you may wear one alone, and its limited category and how many of it |
| `TalentRanks()` | the ranks of each talent you have points in, by spell, or nil |

## What is assumed

Everything assumed about `GetItemStats` is in `ItemStats` and `SettleStat`: that its keys are `ITEM_MOD_*` and
`RESISTANCE*_NAME`, that two keys can name one amount, and that it may or may not include the enchant. The printed
lines settle the last two item by item. An answer from P-ITEM1 or P-ITEM2 changes one of these functions.
