# Forever probes — Ka0s Rating Master

What the WoW Forever client answers for the functions, items and tooltips Rating Master's numbers will come
from. `/rtm probe` reads them all and saves them, so there is nothing to write down while playing.

**Where this stands.** Step 6 was run on 2026-12-30 on four characters (levels 1, 12, 22 and 60). What it showed is in
[forever-quirks.md](forever-quirks.md) under *RatingMaster-specific quirks* and in the text of the probes below. Steps 7 and 8,
Shift and a fight, were run the same day on the level 60 hunter and agree with what is assumed. The owner wants no more runs
(2026-12-30): what is still open is settled from public data, named where it is used.

## Steps for the owner

Do these in order. It takes about five minutes. Nothing here changes your character or your items.

1. Close the game if it is running. Check that a `RatingMaster` folder (or a link to it) is in
   `World of Warcraft/_forever_/Interface/AddOns`. Start **WoW Forever**.
2. On the character list, open **AddOns** and check that **Ka0s Rating Master** is ticked. Pawn and
   RatingBuster can stay on.
3. Log in on the character you play most, ideally one that uses mana. Wear your normal gear, with an enchant on
   at least one piece if you can.
4. If a window asks you to choose a skin, pick any and close it.
5. Put at least one item you could wear in your bags, better three or four: a ring or trinket, a weapon,
   and a piece of armor.
6. Stand somewhere safe, out of combat. Type `/rtm probe`. Chat says "Probe saved. Type /reload to write it to
   disk." and the debug console opens with a short summary. Close the console.
7. Type `/rtm probe shift`. Open your bags and rest the mouse on an item you could wear. Wait two seconds, then
   hold **Shift** for two seconds. Chat says "Recorded 1 of 2." Open your character window and do the same on an
   item you are wearing. Chat says "Shift check saved." If chat says it is the wrong kind of item, rest the mouse
   on the right one and hold Shift again.
8. Type `/rtm probe combat`. Go and hit any enemy and keep fighting for at least five seconds. If you can, rest
   the mouse on an item in your bags while you fight. Chat says "Combat check saved." If it says the fight ended
   too soon, fight another one.
9. Leave combat and type `/reload`. **Without this the results are not written to disk.**
10. Say that the WoW Forever probe is done, with the character's class. The results are read from
    `World of Warcraft/_forever_/WTF/Account/<account>/SavedVariables/RatingMaster.lua`.

If a red error or an error window appears at any step, copy its text and carry on with the next step.

Two extra runs help, if you have the characters: a warrior, paladin or shaman carrying a shield (block value from
Strength), and a second caster. Steps 3 to 6 and step 9 are enough for those. Each character's run is kept beside
the others.

## What is saved

`RatingMasterDB.global.probe`, three lists with the newest run last and at most five runs in each
(`modules/Probe.lua`, `modules/ProbeSections.lua`):

| List | From | Holds |
|---|---|---|
| `main` | `/rtm probe` | client, build, class, level, talents; every conversion function at several inputs; the character sheet's own readings; every worn item's link, stats and tooltip lines, read again without its enchant and gems; the game's comparison for up to eight bag items; the client's item strings and constants |
| `shift` | `/rtm probe shift` | for two presses of Shift: which item it was (`item`) and whether you wear it (`onWorn`), how often the open tooltip was filled in the second before and the second after, and the worn-item tooltips' lines |
| `combat` | `/rtm probe combat` | for one fight, at its start and two seconds in: whether each answer was `plain` or `secret`. No value is kept |

A function the client lacks is saved as `absent`, a secret value as the word `secret`.

## The probes

Each one says what the code will assume until the answer is in. The `Result:` line is the owner's, with the date
and the client build; an agent never fills one.

**P-RATE. Rating to percent.** From step 6, `main` → `functions`: `GetCombatRatingBonusForCombatRatingValue(8, 16)`
and `(11, 28)`. Assumed: 1.60 and 2.00 at every level, which is what the run of 2026-12-30 saved at levels 1, 12, 22
and 60. The owner's RatingBuster screenshot says 2.00 for the first, and the client does not.

Result:

**P-STAT. Attributes to results.** From step 6: `GetAttackPowerForStat`, `GetRangedAttackPowerForStat`,
`GetCritChanceFromStat` and `GetSpellCritChanceFromStat` at 1, 20, 21, 100 and your current value. Assumed: each
answers for the number it is given, and the crit ones answer a fraction (0.01 is 1%), as Blizzard's character
sheet reads them.

Result:

**P-HP. Stamina, Agility and Spirit.** From step 6: `UnitHPPerStamina`, `GetDodgeChanceFromAttribute`,
`GetManaRegenFromSpirit` and `GetHealthRegenFromSpirit`, beside `main` → `sheet`. Assumed: 15 health for each
Stamina past the first 20, which is what the run of 2026-12-30 saved; dodge as a fraction for your current Agility; regen per second for your current Spirit.

Result:

**P-TAL. Talents.** From step 6, `main` → `talents`. Assumed: the active configuration lists every talent of the
three trees with its spell and the ranks you bought.

Result:

**P-ITEM1. Item stats.** From step 6, `main` → `items`: which stats `C_Item.GetItemStats` lists for each worn
item, against its tooltip lines. Assumed: it lists the attributes and ratings printed on the item under
`ITEM_MOD_*` keys and armor and resistances under `RESISTANCE*_NAME`, and a stat it leaves out is read from the
tooltip's lines.

Result:

**P-PLAIN. Plain hit and crit for spells.** Run step 6 with an item worn that says "Improves your chance to get a critical
strike by", without the words melee, ranged or spells, and again without it. Look in `main` → `sheet` at ratings 9, 10 and
11. Assumed: all three rise by the same points, as ratings 6, 7 and 8 did for plain hit on 2026-12-30. Plain crit was
settled from Blizzard's spell and item data (`defaults/Catalog.lua`), not on a character.

Result:

**P-ITEM2. Enchants, gems and set bonuses.** From step 6, the same items beside their `bare` reading (the link
with the enchant and gems taken out). Assumed: `GetItemStats` leaves them out. The reader adds an
enchant or gem unless the printed lines show the answer has it already. The *Ignore enchants and gems*
switch is not offered until this shows the two readings differ by exactly the enchant and gems.

Result:

**P-CMP. The game's own comparison.** From step 6, `main` → `compare`, and from step 7, `worn`: what
`C_TooltipComparison` answers for a bag item, and the same lines as they are drawn under the worn item.
Assumed: the lines come after the item's own text and match what `GetItemComparisonDelta` answers, so they can be
told apart and hidden. For a ring, trinket or one-hander, `delta` is against the first worn item and `more` against
the others. A press is matched to its bag item by `item.guid`, the `guid` of that item's `tooltip`. If they cannot, the setting is not offered.

Result:

**P-SHIFT. Shift and an open tooltip.** From step 7: `fillsBefore`, `fillsAfter` and `firstFillAfter`. Assumed: the
game does not fill a tooltip again just because Shift went down, so the addon redraws its own part.
The probe covers the main tooltip only, not the window a chat link opens.

Result:

**P-SECRET. Secret values in combat.** From step 8, `combat`: which answers were `secret` two seconds into the
fight. Assumed: the character's own values can be, so the last values read outside combat are used, and a secret
value is never compared, added or printed.

Result:

**P-STR. The client's item strings.** From step 6, `main` → `strings`. Assumed: every `ITEM_MOD_*` string the
stats need exists, so tooltip lines are matched in the player's own language.

Result:
