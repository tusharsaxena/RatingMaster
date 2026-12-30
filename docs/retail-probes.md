# Retail probes — Ka0s Rating Master

What the Retail client answers for the functions, items and tooltips Rating Master's numbers will come
from. `/rtm probe` reads them all and saves them, so there is
nothing to write down while playing.

**Where this stands.** All steps were run on 2026-12-30 on a level 10 demon hunter. What it showed is in
[midnight-quirks.md](midnight-quirks.md) under *RatingMaster-specific quirks*. That character had no enchants or gems and nothing in the bags
to compare, so P-ITEM2 and P-CMP need a run on a character at the top level, ideally one that has several main attributes on their gear.

## Steps for the owner

Do these in order. It takes about five minutes. Nothing here changes your character or your items.

1. Close the game if it is running. Check that a `RatingMaster` folder (or a link to it) is in
   `World of Warcraft/_retail_/Interface/AddOns`. Start **Retail**.
2. On the character list, open **AddOns** and check that **Ka0s Rating Master** is ticked. Pawn and
   your other addons can stay on.
3. Log in on the character you play most. Wear your normal gear, with an enchant and a gem on at least one piece
   if you can.
4. If a window asks you to choose a skin, pick any and close it.
5. Put at least one item you could wear in your bags, better three or four: a ring or trinket, a weapon,
   and a piece of armor.
6. Stand somewhere safe, out of combat. Type `/rtm probe`. Chat says "Probe saved. Type /reload to write it to
   disk." and the debug console opens with a short summary. Close the console.
7. Type `/rtm probe shift`. Open your bags and rest the mouse on an item you could wear. Wait two seconds, then
   hold **Shift** for two seconds. Chat says "Recorded 1 of 2." Open your character window and do the same on an
   item you are wearing. Chat says "Shift check saved." If chat says it is the wrong kind of item, rest the mouse
   on the right one and hold Shift again.
8. Type `/rtm probe combat`. Go and hit any enemy or a training dummy and keep fighting for at least five seconds. If you can, rest
   the mouse on an item in your bags while you fight. Chat says "Combat check saved." If it says the fight ended
   too soon, fight another one.
9. Leave combat and type `/reload`. **Without this the results are not written to disk.**
10. Say that the Retail probe is done, with the character's class. The results are read from
    `World of Warcraft/_retail_/WTF/Account/<account>/SavedVariables/RatingMaster.lua`.

If a red error or an error window appears at any step, copy its text and carry on with the next step.

Do not run it inside a dungeon, a raid, a battleground or an arena: the game hides more values there.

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

**P-RATE. Rating to percent.** From step 6, `main` → `functions` and `sheet`:
`GetCombatRatingBonusForCombatRatingValue` for crit, haste, mastery, versatility, leech, avoidance and speed.
Assumed: it answers the percentage for the rating it is given, with diminishing returns included, so the change is
worked out at your current totals.

Result:

**P-STAT. Attributes to results.** From step 6: `GetAttackPowerForStat` and `UnitHPPerStamina`, and which of the
Forever-only functions are `absent`. Assumed: `GetCritChanceFromStat`, `GetSpellCritChanceFromStat`,
`GetManaRegenFromSpirit` and `GetHealthRegenFromSpirit` are absent on Retail, and a result whose function is
missing is not listed.

Result:

**P-TAL. Specialization.** From step 6, `main` → `talents`. Assumed: the specialization is read plainly; talents
count only where a client function already includes them.

Result:

**P-ITEM1. Item stats.** From step 6, `main` → `items`: which stats `C_Item.GetItemStats` lists for each worn
item, against its tooltip lines. Assumed: it lists the attributes and ratings printed on the item under
`ITEM_MOD_*` keys and armor under `RESISTANCE0_NAME`, and a stat it leaves out is read from the tooltip's lines.

Result:

**P-ITEM2. Enchants, gems and set bonuses.** From step 6, the same items beside their `bare` reading (the link
with the enchant and gems taken out). Assumed: `GetItemStats` leaves them out, as it was seen to on WoW Forever. The
reader adds an enchant or gem unless the printed lines show the answer has it already. The *Ignore enchants and gems*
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
