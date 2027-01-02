# Stat colors: design

Date: 2027-01-02. Repo: RatingMaster, alone. Branch: `feat/2027-01-02-stat-colors`.
Mockup the owner approved: https://claude.ai/artifact/GunisPFqQpcGRZFQZf8ebQ (private to the owner). The color table
below is its palette, so this document stands without it.

## Why

The owner reads stats by color. EllesmereUI colors the stats an item prints ("+4 Intellect") and nothing else. What
Rating Master adds after them ("+60 MP, +0.30% spell crit") is plain gray, and the names in its summary are white. The
owner wants one color language for all three places, with colors the player can change.

## Goals

1. **Bright** colors for the names of the item's own stats, on the item's lines.
2. **Dim** colors for the names of what those stats give, in the text Rating Master adds. Same color, softer.
3. The same logic for the names in the summary block.
4. Stats grouped in color families. Every bright and every dim color can be changed.
5. Where EllesmereUI colors a stat, the default bright color is EllesmereUI's exact color.
6. When EllesmereUI's coloring is on, the player is asked once who colors the stats. Default: Rating Master.

## Not goals

- No number changes color, except the amounts in "Amounts" below. Gray amounts in the added text, and the green and red
  of the summary's Change column, stay as they are.
- Rating Master never changes an EllesmereUI setting.
- No coloring of tooltips Rating Master does not write on today.
- No change to LibKa0s, and no other addon takes this palette now.

## It would be a failure if

- a stat was colored twice, or a line flickered between two colors while a bag tooltip refills;
- a grayed line (a stat that does nothing for you, an inactive set bonus) looked active;
- a repeat hover made garbage, or a secret value was touched.

## Approaches

| | How | Trade-off |
|---|---|---|
| **A. Extend the line writer (picked)** | `TipLines` already finds each line by its text, sees through EllesmereUI's colors and rewrites it. It learns to color names. | One writer, one cache. It reaches only lines the reader understood. |
| B. A second pass that colors any stat word on the tooltip | Like EllesmereUI's own pass | Reaches more lines, but duplicates the matching, runs on every refill and can color words that are no stat. |
| C. Let EllesmereUI color, and only color our own text | Least work | Nothing on Retail or without EllesmereUI, and its colors cannot be changed. |

The owner approved the look and handed over how it is built. A is the builder's recommendation and was taken as such.

## What the player sees

### Item lines

- `+4 Intellect +60 MP, +0.30% spell crit`: *Intellect* bright, *MP* and *spell crit* dim, `+60` and `+0.30%` gray.
- A qualifier in brackets, as in "MP5 (not casting)", stays gray. Only the name before it is dim.
- **A line with nothing to add is colored too** ("20 Armor"). Today such a line is not written at all.
- In a sentence ("Equip: Increases attack power by 44."), only the stat's name is colored. The rest keeps the game's
  color. Where the name cannot be found in the sentence, the line stays as the game wrote it.
- A line with two stats has each name in its own color.
- Worn-item tooltips beside the main one get the same colors.
- Grayed lines and inactive set bonuses are not colored.
- A line that names no stat Rating Master lists is left alone.

**One name for several stats** (builder's call). A printed name can count for more than one stat: Hit is melee, ranged and
spell hit. It takes the color of the first of them in the catalog's order, so Hit, Crit, Haste and Spell Power match
EllesmereUI. Two exceptions: Retail's "Primary Stat" takes the color of your own main attribute, and "All Resistances" takes
Spell penetration's, as EllesmereUI gives it. In the summary every stat such a name counts for is bright.

**Without the added text** (builder's call). Coloring does not need *Show text on item lines*. With that off, names are
colored and nothing is added. The tooltip is left alone only when the text, the summary and `colors.own` are all off.
*Color what each stat gives you* is disabled when both the text and the summary are off.

### Amounts on item lines

*Green and red* (default): on a short line, a signed amount is green for plus and red for minus, and an unsigned one is
white. That is how EllesmereUI draws them, so nothing changes for a player who had it on. *As the game writes them*: the
amount is left alone. Sentences keep the game's color with either choice. When EllesmereUI colors the stats, this setting
does nothing and is disabled.

### Summary

A name is **bright when the stat is printed on the item, or on an item that would come off**, and **dim when it only
comes from other stats**. On a cloak with Intellect, Spirit and Armor those three are bright, and Mana, Mana per 5s,
Health per 5s and Spell crit are dim. This holds in every layout (table, bars, gain and lose, totals, two slots) and for
"On use" rows, whose stats count as printed on the item. Amounts, bars, headings and the badge keep their colors.

### Settings: a new page, Stat colors, after Item lines

| Setting | Path | Default |
|---|---|---|
| Color the item's own stats | `colors.own` | on |
| Color what each stat gives you | `colors.gives` | on |
| Color the summary | `colors.summary` | on |
| Stats on item lines colored by (Rating Master, EllesmereUI) | `colors.source` | Rating Master |
| Amounts on item lines | `colors.amounts` | Green and red |
| one bright color for each stat | `colors.bright.<key>` | the table below |
| one dim color for each stat | `colors.dim.<key>` | the table below |

- *Colored by* is offered only while EllesmereUI's stat coloring is on. The choice is kept while it is not offered.
- Under the switches, the colors stand by family, each stat with its bright and its dim swatch on one row.
- Only stats this client has are listed. Hence "Retail only" below is a family on Retail alone.
- Changing a bright color does not move its dim one. The page's Defaults button resets everything on it.
- Beside *Colored by*, a button opens the steps for turning EllesmereUI's coloring off.
- All of it is per profile, like the rest of the addon's settings.

### EllesmereUI, and the first-time question

EllesmereUI has this coloring on WoW Forever only: Forever Essentials, General, Simplified Stats, **Color Stats**.

- **When it is asked:** at login, out of combat, when Color Stats is on, `colors.own` is on and this profile was not asked
  before (`colors.asked`). It waits until the skin picker of a first start is closed. A player who turns Color Stats on
  later is asked at the next login.
- **Step 1, Who colors the stats?** Rating Master (chosen) or EllesmereUI. Choosing EllesmereUI ends here.
- **Step 2, Turn off EllesmereUI's coloring. Optional.** Type `/eui`; choose Forever Essentials, then the General tab;
  scroll to Simplified Stats and turn off Color Stats. A line shows whether it is still on and follows the setting while
  the window is open. Done works either way.
- Closing the window at any point counts as asked, and keeps Rating Master.
- **With Rating Master chosen and Color Stats still on**, Rating Master's colors replace EllesmereUI's on every line it
  understands. Turning it off is tidier, not needed.
- **With EllesmereUI chosen**, its names and amounts on the item's lines stay untouched. Rating Master still colors what it
  adds and the summary. If Color Stats is later turned off, or EllesmereUI is gone, Rating Master colors the names again.

## Deviation from the standard: needs the owner's yes

skinning-§7 and §9 want text an addon writes on `GameTooltip` to take its colors from the skin, and option defaults to follow
it. Stat colors do neither: they are the same in every skin, because they match EllesmereUI's and the player learns them
by heart. This is an accepted deviation for this addon, with Aura Master's own colors as the precedent. It becomes a row
in `docs/ARCHITECTURE.md`, *Documented deviations*, in the change that adds the palette. The gray of the added amounts, gain
and loss still follow the skin.

## How it is built

- **Detection** goes in `NS.Compat`: `EllesmereUI._SimplifiedStats.Get("colors")`, type-checked and called through
  `Compat.Try`. It is a private entry of that addon, so anything but `true` reads as "not on", and nothing is asked.
- **The palette** is one table in `defaults/`, keyed by catalog key: family, bright, dim. The profile defaults, the schema
  rows and the page all read it. A test requires every catalog key to be in it once.
- **The name's place in a line** comes from the client's own strings, as the rest of `LineText` does, so it works in every
  language and no English is typed. It is worked out in `TipLines.Build`, once for each answer.
- **Writing:** `TipLines.Build` gives the finished text. `withColors` today keeps another addon's colors and adds after
  them. With Rating Master as the source it uses our text instead. Its cache stays.
- **Order:** EllesmereUI's pass runs before ours today. If it ever runs after, it finds its label already inside a color
  code and leaves the line alone.
- **The kept views** in `ItemTip` must be dropped when a color, a switch, or EllesmereUI's Color Stats changes. Its
  comparison is by value one level deep, so the nested `bright` and `dim` tables need their own.
- **Secrets:** nothing new is read from a tooltip. The line's text is asked for through `Compat.LineOf`, as now.

## Limits to record in `docs/known-limitations.md`

- With EllesmereUI's **Shorten Equip Lines** on, the lines it reworded are not understood, as today. They keep whatever
  color EllesmereUI gave them. The owner has this off.
- "Speed 2.60" at the right of a weapon's damage line is not colored, as EllesmereUI does not either. Weapon speed's colors show
  in the summary alone.
- A stat whose name does not stand in the client's sentence is not colored there.

## Colors

Source "EllesmereUI" is the exact value from its `FOREVER_STAT_HUES`, by the stat it uses it for. It gives some stats the
same color, and so do we (owner, 2027-01-02). "Ours" is a shade near the closest relative, for what it has no color for.

| Family | Stat | Key | Bright | Dim | Source |
|---|---|---|---|---|---|
| Physical | Strength | `strength` | `#C79C6E` | `#9D8163` | EllesmereUI |
| Physical | Attack power | `attackPower` | `#FF8C42` | `#C3784C` | EllesmereUI |
| Physical | Ranged attack power | `rangedAttackPower` | `#FF8C42` | `#C3784C` | EllesmereUI |
| Physical | Weapon damage per second | `weaponDps` | `#E8743A` | `#B96D49` | ours |
| Physical | Weapon speed | `weaponSpeed` | `#D9B48F` | `#AA927A` | ours |
| Hit | Hit | `hit` | `#FFA94D` | `#C48C54` | EllesmereUI |
| Hit | Ranged hit | `rangedHit` | `#E8A05A` | `#B48559` | ours |
| Hit | Spell hit | `spellHit` | `#FFC384` | `#C49D75` | ours |
| Hit | Expertise | `expertise` | `#FFA94D` | `#C48C54` | EllesmereUI |
| Crit and Spirit | Crit | `crit` | `#FFD100` | `#C4A744` | EllesmereUI |
| Crit and Spirit | Ranged crit | `rangedCrit` | `#EFC430` | `#B99E4A` | ours |
| Crit and Spirit | Spell crit | `spellCrit` | `#FFDB4D` | `#C5AE5A` | ours |
| Crit and Spirit | Spirit | `spirit` | `#FFE082` | `#C5B176` | EllesmereUI |
| Agility and haste | Agility | `agility` | `#ABD473` | `#8CA86A` | EllesmereUI |
| Agility and haste | Haste | `haste` | `#7FE3D4` | `#74B2A8` | EllesmereUI |
| Agility and haste | Spell haste | `spellHaste` | `#A8EDE2` | `#8DB9B2` | ours |
| Health | Stamina | `stamina` | `#EF5350` | `#C5605A` | EllesmereUI |
| Health | Health | `health` | `#EF5350` | `#C5605A` | EllesmereUI |
| Health | Health per 5s | `healthRegen` | `#E57373` | `#B66B69` | EllesmereUI |
| Mana | Intellect | `intellect` | `#69CCF0` | `#65A2B9` | EllesmereUI |
| Mana | Mana | `mana` | `#4FC3F7` | `#569CBD` | EllesmereUI |
| Mana | Mana per 5s | `manaRegen` | `#4FC3F7` | `#569CBD` | EllesmereUI |
| Mana | Mana per 5s (not casting) | `manaRegenResting` | `#85D5F9` | `#76A8C0` | ours |
| Casting | Spell damage | `spellDamage` | `#C77DFF` | `#9D6EC2` | EllesmereUI |
| Casting | Spell penetration | `spellPenetration` | `#B39DDB` | `#9082AA` | EllesmereUI |
| Casting | Healing | `healing` | `#4EC9B0` | `#569F8E` | EllesmereUI |
| Armor and skill | Armor | `armor` | `#B0BEC5` | `#8F989D` | EllesmereUI |
| Armor and skill | Defense | `defense` | `#B0BEC5` | `#8F989D` | EllesmereUI |
| Armor and skill | Weapon skill | `weaponSkill` | `#B0BEC5` | `#8F989D` | EllesmereUI |
| Avoidance | Dodge | `dodge` | `#64B5F6` | `#5F92BC` | EllesmereUI |
| Avoidance | Parry | `parry` | `#64B5F6` | `#5F92BC` | EllesmereUI |
| Avoidance | Block | `block` | `#64B5F6` | `#5F92BC` | EllesmereUI |
| Avoidance | Block value | `blockValue` | `#64B5F6` | `#5F92BC` | EllesmereUI |
| Magic schools | Holy damage | `holyDamage` | `#FFF2B0` | `#C6BE94` | EllesmereUI |
| Magic schools | Fire damage | `fireDamage` | `#FF6B35` | `#C46444` | EllesmereUI |
| Magic schools | Nature damage | `natureDamage` | `#4CAF50` | `#579457` | EllesmereUI |
| Magic schools | Frost damage | `frostDamage` | `#3FC7EB` | `#509EB5` | EllesmereUI |
| Magic schools | Shadow damage | `shadowDamage` | `#A335EE` | `#9658CA` | EllesmereUI |
| Magic schools | Arcane damage | `arcaneDamage` | `#FF7EB6` | `#C47092` | EllesmereUI |
| Magic schools | Fire resistance | `fireResist` | `#FF6B35` | `#C46444` | EllesmereUI |
| Magic schools | Nature resistance | `natureResist` | `#4CAF50` | `#579457` | EllesmereUI |
| Magic schools | Frost resistance | `frostResist` | `#3FC7EB` | `#509EB5` | EllesmereUI |
| Magic schools | Shadow resistance | `shadowResist` | `#A335EE` | `#9658CA` | EllesmereUI |
| Magic schools | Arcane resistance | `arcaneResist` | `#FF7EB6` | `#C47092` | EllesmereUI |
| Retail only | Mastery | `mastery` | `#D0A0F0` | `#A485B9` | ours |
| Retail only | Versatility | `versatility` | `#E8D2A6` | `#B5A78B` | ours |
| Retail only | Leech | `leech` | `#E59A9A` | `#B28080` | ours |
| Retail only | Avoidance | `avoidance` | `#64B5F6` | `#5F92BC` | ours |
| Retail only | Speed | `speed` | `#81C784` | `#719E72` | ours |

## Checks

- Headless, on both clients: each kind of line (short, sentence, two stats, grayed, set, enchant, use effect, unknown), with
  EllesmereUI's colors on it and without, for both sources and both amounts; every summary layout; the switches one by one;
  a color change dropping the kept views; a repeat hover making no garbage; detection with EllesmereUI absent, without the
  entry, and with one that raises.
- In game, by the owner: the cloak from the mockup with Color Stats on and off; a bag item held under the cursor for
  flicker; the first-time question, both choices, and closing it with Esc; a color changed and seen at the next hover.
- Smoke rows go in `docs/smoke-tests.md` with blank results.
- The docs to update: `settings-panel.md`, `schema.md`, `data-flow.md`, `known-limitations.md`, `module-map.md`,
  `ARCHITECTURE.md`, `DEPENDENCIES.md` and the README.

## Left to the builder

File names and the split between them, the wording of tooltips, the exact layout of the page within the library's
widgets, and the window's size.
