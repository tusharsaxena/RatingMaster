# Data flow — Ka0s Rating Master

## Lifecycle

- **File load.** Each setup file builds its module or its degradation stub.
- **`OnInitialize` (ADDON_LOADED).** The store, the migrations, the skin, the slash commands
  (`/rtm`, `/ratingmaster`) and the settings category.
- **`OnEnable` (PLAYER_LOGIN).** The launcher, then the latch: the `disabled` hold follows the stored
  `enabled`. A profile that has not closed the first-run skin picker gets it some
  seconds later, in the idle moment after the login (`NS.OfferSkinPicker`).

## Event subscriptions

| Event | Handler | Why |
|---|---|---|
| `PLAYER_REGEN_DISABLED` | `addon:OnEnterCombat`, `addon:OnProbeCombat` | Combat ends test mode; an armed probe reads the fight |
| `PLAYER_ENTERING_WORLD`, `PLAYER_EQUIPMENT_CHANGED`, `PLAYER_LEVEL_UP`, `PLAYER_LEVEL_CHANGED`, `PLAYER_TALENT_UPDATE`, `PLAYER_SPECIALIZATION_CHANGED`, `TRAIT_CONFIG_UPDATED`, `ACTIVE_COMBAT_CONFIG_CHANGED`, `PLAYER_ROLES_ASSIGNED` | `addon:OnCharacterChanged` | Read the character again, and drop what was worked out for the old one |
| `SPELLS_CHANGED` | `addon:OnSpellsChanged` | The same, when a trainer has just taught you to dual wield; nothing for any other spell |
| `UNIT_STATS`, `COMBAT_RATING_UPDATE`, `MASTERY_UPDATE`, `PLAYER_REGEN_ENABLED` | `addon:OnCharacterValues` | Read the character's numbers again at the next new item; `UNIT_STATS` for another unit is passed over |
| `MODIFIER_STATE_CHANGED` | `addon:OnDetailKey` | Full detail on a tooltip that does not refill itself |
| `MODIFIER_STATE_CHANGED` | the probe's own target | Only while `/rtm probe shift` is armed |

All but the probe's are registered from `NS.FEATURE_EVENTS` by the stand-up and dropped by the stand-down, which also
disarms the probe. The character's events only set a mark: nothing is read until an item needs it, or the live preview while
it is up.

## The stand-down

Writing `enabled = false`, or a perf capture's hold, runs `NS.StandDown`: test mode ended, the skin picker
closed, the tooltip hook taken off and its kept blocks dropped, every event, timer and bus registration dropped. The stand-up replays the bus record and
re-registers from current state (slash-commands-§7).

## General visibility

`NS.MayShow()` answers whether tooltips get this addon's text right now: no while stood down, else what the
General visibility setting says about combat. A tooltip module asks it before it writes anything.

## From a link to numbers

`NS.Reader.Read(link)` answers `{ link, equipLoc, classID, subClassID, stats, lines, use, uncounted, set, barred }`, or nil and why:
`"pending"` while the client is fetching the item, `"secret"` when part of it may not be read, nothing for what is
not gear.

- `Compat.ItemStats` comes first. A stat it leaves out is read from the tooltip's lines, and `Compat.SettleStat`
  joins the two so that each stat is counted once. `GetItemStats` leaves enchants out, so an enchant's line is added
  unless the printed amounts show it is in already.
- `NS.LineText` knows a line by the client's own strings. A string and a line are both brought to one shape
  ("+13 Intellect" and "%c%s Intellect" are "+# intellect"), so a line is one table lookup in any language. The table is
  built on the first read, about 4 ms offline with the client's real strings; one item then takes about 0.3 ms.
- An equip effect prints its spell's description, which no string holds. `Catalog.INPUTS` names those spells and the
  client is asked for the words. While they are on their way, an item with an unread percentage answers `"pending"`, ten
  times at most.
- An enchant joins its stats in one line ("Stamina +4 and Armor +32"). It is split at the client's own "%s and %s" and at
  `/` and commas, and counts only if every part is a stat with a name the client gave.
- A "Use:" effect that raises a stat for a while goes in `use`, never in `stats` (`NS.UseEffect`). `defaults/UseEffects.lua` says, by
  the item's spell, how long it lasts, its cooldown and the stats; the line says the amount, as the one number left when the
  seconds and the numbers the data names are taken out. No word is read, so it works in any language. A line that does not
  fit its row stays not counted.
- Other use and proc effects, set bonuses, and lines that look like a stat but match no string go in `uncounted`. A line
  whose number `GetItemStats` already gave is left out of it, unless another line said that number as a percentage. On
  WoW Forever an enchant's line is never left out this way.
- `stats` uses the catalog's keys. Hit, crit, haste and the like hold the rating on the item there; the converter turns
  them into percentages. `Catalog.INPUTS` holds the few item stats that are no result: percentages printed on the
  item, and one weapon skill each.

## From numbers to results

`NS.Converter.Convert(item.stats, NS.Context.Get(), opts)` answers `{ [catalogKey] = { value, estimate, from } }`.
The comparer calls it.

- `NS.Context` keeps one table about your character: totals, ratings, talents, worn links. A value read outside
  combat is kept through a fight, and a secret never replaces it. Where a client function itself answers secrets in a
  fight, `perPoint` stands in: what one more point was worth when it could last be read.
- `NS.Context.Signature()` changes with gear, talents, specialization, role and level, so a result can be kept under it. It
  also changes when a character first seen in a fight can be read properly.
- The game reports new gear before your new totals, and in a fight the old totals are kept until it ends. Until the
  numbers have caught up outside combat the signature says `settling`, and what was worked out meanwhile is dropped after.
- `UNIT_STATS` and its like read the numbers alone. The talents and worn links are read again only when they may have changed: new
  gear reads the links and not the talents.
- Points in several weapon skills count as the best one of the weapons you hold, never as their sum.
- A conversion need not be a straight line, so each is what you have with the item less what you have without it.
  `opts.without` takes the worn item's stats off first. For a swap, convert both items `without` the worn one: the two
  totals then differ by exactly what changes.
- A talent or racial trait that raises an attribute is applied before the attribute is converted; one that raises a whole result
  (health, mana, block value) is applied last. `from` keeps the points printed on the item.
- `estimate` is true only for a published formula. There is none today: every number is the client's or comes from
  Blizzard's own interface code and data.

## From one item to a comparison

`NS.Comparer.Compare(item, worn, ctx, opts)` answers what wearing the item would change, or nil for one your class can
never use. `worn` is `{ [slot] = Item }` for the slots `Comparer.Slots(item, ctx)` names. `NS.Answer`
calls it.

- First it plans the swap: one item comes off, either of two, both hands, or none. The plan's `mode` and `notes` are
  words for the tooltip to turn into text; `against` names the slot. Then each swap is one column of rows, `{ total,
  change, estimate }`.
- A slot you wear something in that `worn` does not hold answers `"pending"`. It is never taken for an empty one.
- A unique item is compared with its twin alone, since it can go nowhere else. A free slot is filled first.
- With two weapons coming off, damage per second and speed are your main hand's. The note `weaponAgainstMainHand` says
  so.
- `broken` lists the set bonuses the swap loses. The client's text for an active bonus does not say how many pieces it
  needs, so `sure` is false where the count you have leaves it open.
- `opts.score(item, off)` gives each column its upgrade figure. `best` needs one for both columns. A figure without a
  percentage is of a worn item worth nothing or less, so that column is the better one.

## The upgrade figure

`NS.Score.Upgrade(item, off, cfg, ctx)` answers `{ kind, percent, source }`: the new value less the old, over the old.
`kind` is `up`, `down`, `same` or `empty`; `percent` is never negative.

- *Automatic* uses Pawn when it is loaded and has a scale for you, else your own weights, else there is no figure. While
  Pawn starts up the answer is `"pending"`, so your weights are not shown for a moment first.
- Pawn's scale is the one you show for your specialization or talent tree, your own before a built-in one. With
  neither to go by, it is the class's scale that values the new item highest. LibKa0s picks it.
- The value read from Pawn counts the enchant and gems, as the rows above the figure do. Pawn's own tooltip lines leave
  them out, so its percentage can differ. Pawn keeps nothing for an item without stats, such as a trinket with only a
  proc effect: that one counts as 0. An item with stats that Pawn has no value for yet is `"pending"`.
- A use effect counts spread over all the time: its points times its seconds over its cooldown, on both sides, unless
  `upgrade.useEffects` is off. Pawn passes over every "Use:" line, so its scale is asked what those points are worth
  (`Compat.PawnWorth`, by Pawn's own names from `Score.ForPawn`) and that is added.
- No old value above zero means no percentage. When both sides are worth nothing there is no figure.
- Own weights take what comes off as the comparison adds it up (`Comparer.Taken`): of two weapons, the main hand's damage
  per second and speed.
- Own weights are per printed point, and add up: plain attack power counts for `attackPower` and for
  `rangedAttackPower`. A Pawn string's `Ap`, `SpellPower` and `AllResist` are shared out so that such an item keeps its
  worth. A stat this client does not have, or no row for, comes back in `skipped`.

## The kept answers

`NS.Answer.For(link, guid)` answers `{ item, result, comparison }`, or nil and why (`"pending"`, `"secret"`, or nothing for
what is not gear). It is the one call the tooltip needs.

- An answer is kept until `Context.Signature()` or the figure's settings change, or Pawn's window closes. A repeat hover
  is a table lookup that makes no garbage, but for an item you wear: about 0.1 KB to ask which copy it is. `"pending"` and `"secret"` are never kept.
- An item whose link is that of something you wear is the worn one, unless the tooltip's `guid` says it is another copy: then it
  is compared like any other. Which one you wear is asked at each such hover, since swapping two copies changes no link.
- What you wear is read once and shared by every item compared with it. After 500 items the store starts afresh.
- If only the figure is missing, the rest is answered without it and made again at the next ask, ten times at most.
- The weights are compared as a table, by identity. A settings write stores a new table, so never edit them in place.

## The text on the item's lines

An item tooltip is filled → `ItemTip` → `Answer.For(link, guid)` → `TipLines.Build` → `TipLines.Write`.

- The reader keeps what each line gives in `item.lines`, by the text the client sent. The tooltip's lines are looked up
  by their text there, so an unknown line, and one another addon wrote, is left alone. One that another
  addon only colored, as EllesmereUI's Simplified Stats does, is looked up without its colors and keeps them. A line
  that was written reads differently after, so it cannot be written twice.
- A line gets its share of `answer.result`, the numbers the block shows. An item's own Intellect and its enchant's then add up
  to the block's figure.
- Results come in the order of your stat list, in short names (`TipText.Short`): the *always* ones, and with the key for
  full detail the *shift* ones too. A line that gives only those stays as the game wrote it until then. The game wraps the
  line at the tooltip's width. What the line prints itself is left out. A rating is said as its
  percentage alone, with no name when the line has no other number.
- A line whose words are in no client string is still written after when `GetItemStats` has one stat of that very
  amount left over, and no other line or stat could be meant.
- A set bonus is no part of the item's stats. Its text says what it would add to you as you are.
- The worn-item tooltips beside the main one (`TooltipBlock.IsComparison`) get this text and no block.
- The texts are kept with the block's views, under the same rules, one set plain and one in full detail.
- The text stands at the very end of the line, after a sentence's full stop too: the results in the quiet gray, with no sign before them,
  and their names in their softer colors.
  How it looks, one result or several, is `styled` in `modules/TipLines.lua` and nothing else.

## The colors of stats

`StatColors.Ours()` → `TipLines.Build` (`own`, `name`) for the lines, and `StatColors.Printed` → `TipView.Build` (`name`) for the block.

- A name is bright where an item prints the stat, and softer where it only comes of other stats. In the block a stat is bright
  when the item, or one that would come off for it, prints it or something that stands for it.
- The client's own strings say where a name stands in a line (`LineText.Names`), so it works in every language. The
  colors are the profile's, and its defaults come from `defaults/StatPalette.lua`.
- On a short line the amount gets its color too, `colors.amounts`. In a sentence only the name does.
- While EllesmereUI's Color Stats is on and `colors.source` says `ellesmere`, the item's own lines are left as they are, and the
  text after a stat and the block are colored by us all the same. With `ratingmaster` a line we color loses EllesmereUI's colors.
- A bonus of a set you do not wear enough of stays gray, names and all.
- The kept texts and views go when any setting was written (`NS.Live.stamp`) and when EllesmereUI's answer changes, which is
  asked at each hover and makes no garbage.
- `ColorQuestion` asks once in a profile, in the idle moment after a login: with `colors.own` on, `colors.asked` off and Color
  Stats on, after the skin picker of a first start, and not in a fight. A fight hides the window and gives it back. Closing it is
  an answer; a change of profile, the stand-down and a hidden interface are none.

## The block in the tooltip

An item tooltip is filled → `ItemTip` → `Answer.For(link, guid)` → `TipView.Build` → `TipBlock.Draw`.

- The block goes on `GameTooltip` and `ItemRefTooltip` only, after `NS.MayShow()`, `summary.enabled` and the library's
  forbidden check. Its work runs under the library's re-entry guard, since Pawn fills a hidden tooltip of its own.
- The tooltip is marked with the link until it is cleared. The client clears and refills a bag item's about five times a
  second, which is how a change of gear or the key for full detail shows there.
- What a use effect gives while it is up, and what one that comes off gave, stand on lines of their own under the rows, with the
  part of the time it can be up. Never in a row: it is not there all the time.
- `TipView` is plain: it takes an answer, the settings, a stat list and a text size, and gives lines. It asks the game
  nothing. A view is kept with its answer, one plain and one in full detail, until a `summary` setting, a list, the skin
  or the client's quality colors change. The settings and those colors are compared at each hover, so writing one needs no message.
- What a hover reads of the settings is `NS.Live`: the General visibility and the profile's groups by reference. `NS.ReadLive`
  makes it again on every write, before the message goes out, and when the profile changes.
- The first line names what comes off (`TipText.Against`): *vs. Equipped* or *Best swap*, then each worn item's name in its
  quality's color. The names come with the item from `Compat.ItemFacts`. A long one goes on a row of its own.
- What stands between a line's two sides is hung there by `TipBlock` at a fixed width scaled by the tooltip's text size.
  A see-through picture in the right side keeps its room. The tooltip's width is never read, since it can be secret.
- A rating's result is a percentage. A figure counts as changed by what is written: 0.001% is no change.
- An item still loading is asked for again every 0.3 s, ten times at most for each fill, and out of combat its block is
  then added.
- The key changes the block alone, so it refills nothing for an item without one. It refills a tooltip the client does
  not refill itself, unless its owner wrote on it by hand (Taint Notes in [ARCHITECTURE.md](ARCHITECTURE.md)).
- In the idle moment after the login the table of the client's strings is built, a few rows a frame and out of combat, so
  the first hover does not pay for it. A hover that comes sooner finishes it at once.

## The game's own changes

The game writes a worn item's tooltip → `TipCompare` (a post-hook) → its changes are read back and emptied → the game
sizes the tooltip.

- Off unless `compare.hideGame` and `summary.enabled` are both on, `NS.MayShow()` says yes, and the item compared is on
  `GameTooltip` or `ItemRefTooltip`. The block stands in for these lines, so where it cannot go they stay.
- The lines are the blank one, the header, a second item's name, the changes, and the hint about the key. Each change has
  to be what the client answers when asked for it, or none is touched. Lines another addon added stay.
- A tooltip cannot give a line back. An emptied one is expected to have no height; the game puts a small gap between lines.
- What the client answered is kept for as long as the comparison is the same, so a tooltip that fills itself again asks
  nothing new.
- The key still cycles items while its hint is hidden.

## Test mode

`NS.ToggleTestMode` is the one handler behind `/rtm test`, the launcher entry and the settings checkbox.
Combat, the stand-down, closing the settings or a second toggle ends it, and each change is sent as `TEST_MODE_CHANGED`.
`modules/Preview.lua` hears it and shows the live preview.

- Turning it on opens the settings at Summary, unless one of our pages is showing. If they cannot be opened, test mode goes
  off again and a line says why.
- The preview is a child of the game's settings window. It goes off the screen with it, and that ends test mode when the
  settings are closed, not when the interface is hidden.
- It stands at the right of the settings, or at the left where the right has no room. Where neither has, it covers part of the
  list of categories.
- It is drawn again after a settings write, a skin switch, and your specialization, talents and level. The game says your new
  numbers after those (`UNIT_STATS`, `COMBAT_RATING_UPDATE`, `MASTERY_UPDATE`), so they draw it once more, a frame later.
- The skin picker's eye turns test mode on. Opening the picker does not.

`SampleItems.Answer(key, profile)` → `Answer.Make` (the comparer, the converter and the scorer) → `ItemTip.Build` →
`TipLines.Write` and `TipBlock.Draw`. From `Answer.Make` on it is the path of a real item.

- A sample has points on lines and no results. The points are those your class and build is played for.
- A sample's `link` is a table, never a string, so no client function can be handed one. What it is compared with is worn
  in a copy of your character. Nothing of a sample is kept.
- Pawn cannot be asked about an item that does not exist. Unless the figure comes from your own weights, the samples are
  scored with example weights, and a line under the tooltip says so.
- It is drawn again after a settings write (once for a page's Defaults), a profile change, a skin switch, and a new level,
  talent or specialization.
- General visibility does not count there.
