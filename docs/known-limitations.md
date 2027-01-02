# Known limitations — Ka0s Rating Master

What the addon does not do, or does not know, today. What it leaves alone on purpose is in [scope.md](scope.md).

## Not settled yet

- The look of the text on item lines and of the block has no result from the game yet ([smoke-tests.md](smoke-tests.md)). The widths of its columns are guesses for text of
  size 12, scaled with yours, because the tooltip's own width may not be read.
- No number is worked out from a published formula today, so none has a ~, and Mark estimates with ~ is not offered.
- The live preview has no result from the game yet either: its place, its size and its layers were worked out from Blizzard's source.

- Next to RatingBuster both addons write what a stat gives, so a tooltip says it twice. One chat line a session says so,
  and neither addon is turned off.

## The text on item lines

- A line gets text only when its words are in the client's own strings, or its number is the one stat
  `GetItemStats` has left over. Any other line stays as it is, though its stat is counted in the block.
- A percentage the line prints itself gets nothing more. Agility and the like show what they give, never what a talent
  makes of the attribute.
- An effect whose words the client does not send within 2.5 seconds is listed as not counted, and looked at again half a
  minute later.
- Points of attack power for melee alone go to Pawn as attack power, which it counts for ranged attacks too. Only a change of
  two use effects at once can bring that about.
- With the block switched off, a `~` has no footnote.
- A worn item beside the main tooltip that is still loading stays as it is until the next hover.
- A line's text is found by comparing it whole, colors aside. An addon that puts an item's lines in other words before this
  one runs, as EllesmereUI's Simplified Stats does with Shorten on, keeps them as it wrote them.

- With the key held a line can be long: ten Agility on a hunter gives six results, on two or three rows. Set the ones you do
  not want to Never on the Stats page, which takes them out of the block too.
- On Retail many enchants print a name and no number ("Enchant Ring - Eyes of the Eagle"). They are listed as not counted. So is
  a gem's "Primary Stat" in a language whose gems word it otherwise than the specialization page.

## The colors of stats

- Only a line the addon understands is colored. What EllesmereUI's Simplified Stats rewrote, with Shorten Equip Lines on or
  by joining two lines into one, keeps the colors EllesmereUI gave it.
- A sentence can word a stat differently than its name does. Then the part that is found is colored: "Mana" in a sentence
  about mana every 5 seconds.
- "Speed" at the right of a weapon's damage line is not colored.
- The live preview never shows EllesmereUI's colors. While they are chosen and on, the sample's own lines have none.
- EllesmereUI's setting is read through an entry that addon keeps for itself. If it goes, nothing is asked and Rating Master
  colors the stats.
- The stats' colors are the same in every skin ([ARCHITECTURE.md](ARCHITECTURE.md), *Documented deviations*).

## The block

- An item whose name the client has not got is called by its place, such as Ring 1, or *the item you wear*. That stays
  until your gear changes.
- The worn-item tooltips beside the main one, and other addons' tooltips, get no block.
- An item that finishes loading in a fight gets its block the next time the tooltip is filled.
- In a fight, the key for full detail does nothing to a tooltip opened from a chat link until it is opened again.
- Some addons write lines of their own on the game's tooltip after the item, such as a row of Ka0s Loot History or a
  gear cell of Ka0s Better Who. Pressing or letting go of the key over one changes nothing, since filling it again
  would wipe those lines. Hold the key before you hover.

## The game's own changes

- Taking them off has not been seen in the game: how the lines are written was read in Blizzard's source. If the game
  does it another way they stay as they are, and `/rtm diagnostics` then says `found` more often than `hidden`.
- A little room may be left where the lines were, since a tooltip cannot give a line back.
- They go for every item compared, also one the block has nothing to say about or that is still loading.
- They stay while the block is switched off, and beside other addons' tooltips.

## The live preview

- The samples' points are made up and the same at every level, so they can be far from the items you find.
- It does not follow a key you hold. Press With Shift instead.
- On a small screen there is no room beside the settings, so it covers part of the list of categories. Drag it by its title bar.
- It shows no worn item beside the sample, so Hide the game's own comparison lines changes nothing in it.

## The settings

- The Stats and Upgrade figure pages offer the builds of the class you are playing. Another class's lists and weights in the
  same profile are kept, and only Defaults on the page reaches them.
- On WoW Forever a list or weights you set before your first talent point count for each talent tree you have changed nothing
  for. The first change you make for a tree starts from them and is the tree's own. With the same number of points in two
  trees the class's own are used again.
- Change your talents or specialization with one of those two pages open, and it follows the next time you open it.

## Reading an item

- A stat that `GetItemStats` leaves out, on a line whose words are in none of the client's strings, is listed as
  not counted. An effect's own description can be such a line. The percentage lines for ranged, spell and melee attacks
  are read by asking the client for the words of a few spells (`spells` in `defaults/Catalog.lua`); a translation that
  words an item's effect in yet another way is listed as not counted.
- An enchant is counted when every part of it is a stat under the name the client gives it, as in "Stamina +4 and
  Armor +32". "Healing Spells +24", "All Stats +4" and enchants that print a percentage are listed as not counted.
- Bonuses against one kind of enemy ("+33 Attack Power against Beasts") are listed as not counted and are never added to
  attack power.

## Turning stats into results

- On WoW Forever the client's conversion functions were read once, on 2026-12-30, at levels 1, 12, 22 and 60. In
  combat, and on Retail, what they answer has not been checked. The probes
  ([forever-probes.md](forever-probes.md), [retail-probes.md](retail-probes.md)) ask them.
- Points of Defense are shown as Defense. The dodge, parry and block they bring are not added to those results.
- Three racial traits on WoW Forever are counted, for a character of that race: The Human Spirit (10% Spirit), a
  gnome's Expansive Mind (5% mana) and a tauren's Endurance (5% health). A troll's Regeneration, which raises health
  regen, is not. Traits that add a flat amount, such as 1% crit, do not change what an item is worth.
- Mana per 5s (not casting) is all of Spirit's regen. A talent that keeps part of it going while you cast adds that
  part to Mana per 5s too, so the two are not meant to be added together.
- On Retail no talent is counted unless a client function already includes it, and the parry a tank gets from
  Strength is not shown.

## Comparing

- After a change of gear in a fight, results use your totals from before it until the fight ends.
- Weapon skill shows the largest gain among your weapons. Losing points for one weapon while gaining as many for another
  shows no change.
- A second copy of an item you wear is told from the worn one by the id the tooltip gives. A link in chat has none, so there
  the item is taken for the one you wear.
- An active set bonus does not say how many pieces it needs. With more pieces on than a bonus must have, the addon can
  only say it may be lost.
- Against two weapons, a two-hander's damage per second and speed are compared with your main hand's alone,
  in the rows and in the figure from your own weights.
- With a shield, or anything else that is no weapon, in your off hand, a one-hander is compared with your main hand
  alone, also when you can dual wield. To see it against a second weapon, hold one.
- An item for other classes gets no comparison only if the client marks its Classes line as one you do not meet, which
  has not been checked in the game. Otherwise it is compared like any other.

## The upgrade figure

- It is about the item, not your whole character, and it can differ from Pawn's own figure, which leaves enchants out.
- A use effect that raises a stat for a while counts as if you used it every time it is ready, spread over its cooldown. What
  it adds under a condition ("doubled in Snowy areas") is left out and listed as not counted.
- Use effects are known by their spell (`defaults/UseEffects.lua`, from Blizzard's public data). One that is not in that list, that
  stacks, fades or is random, or that heals or does damage, is not counted.
- With Pawn, an effect that raises ranged hit or ranged crit alone adds nothing to the figure: Pawn has no name for either.
- A trinket whose worth is all in a proc effect, or in a use effect that is not counted, is worth nothing to it, with Pawn as
  with your own weights. Against one of those there is a badge and no percentage.
- Pawn does not say when a scale is edited. Kept figures are dropped when its window closes, so a change made any
  other way waits for a change of gear or a `/reload`.
- A bear is valued as a cat unless you were given the tank role, or show a Pawn scale of your own.
- On WoW Forever an item's plain hit, crit and haste are also spell hit, crit and haste, so with your own weights such
  an item is worth both weights together. From a Pawn string with a plain and a spell weight for one of them, a plain
  item is worth the larger of the two, and one for melee alone what the plain weight has over the spell one.
- Your own weights cannot tell a main-hand weapon from an off-hand one. From a Pawn string, weapon speed, feral attack
  power, resilience, sockets and armor types are left out and named.

## Talents that are not counted on WoW Forever

`defaults/Talents_Forever.lua` holds the talents that always raise a stat or turn one into another, each with its
source. No such talent was left out for want of a source. These also touch a stat, but only some of the time or
for one spell, so an item's worth cannot include them. All were read in build 1.60.1.71619 at
[wago.tools](https://wago.tools/db2/Spell?build=1.60.1.71619).

| Class | Talent | Why not |
|---|---|---|
| Druid | Heart of the Wild, its Stamina and Strength | In Bear Form or Cat Form alone. Its Intellect is counted |
| Druid | Thick Hide, Moonkin Form | Armor in a form alone |
| Druid | Predatory Strikes | Attack power in a form, from your level and not from a stat |
| Hunter | Spirit Bond | Health regen while your pet is out |
| Hunter | Rapid Recuperation, Resourcefulness | Mana regen for a few seconds |
| Mage | Arcane Blast | Spell damage from Intellect, for a few seconds after each cast |
| Mage | Arcane Wrath | One spell's own damage, from mana |
| Mage | Frost Warding, Arcane Shielding | They strengthen armor spells |
| Priest | Spirit Tap, Dark Inspiration | Spirit for a while |
| Priest | Inspiration, Improved Inner Fire | Armor from a spell |
| Shaman | Ancestral Healing | Armor for a while |
| Shaman | Improved Stormstrike | Mana regen for a while |
| Warlock | Demonic Knowledge | Spell damage from your level, with a demon out |
| Warlock | Soul Harvest, Demonic Aegis | Mana regen for a while; stronger armor spells |

Warriors and rogues have none. Talents that add a flat amount, such as 5% crit, do not change what an item is worth.
