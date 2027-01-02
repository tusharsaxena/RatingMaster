# Rating Master (Retail and Forever)

![Interface](https://img.shields.io/badge/Midnight-12.1.7-purple)
![Interface](https://img.shields.io/badge/Forever-1.60.1-brown)
![CurseForge Version](https://img.shields.io/curseforge/v/1929850)
<br>
[![License](https://img.shields.io/badge/License-MIT-orange)](LICENSE)
[![Standard](https://img.shields.io/badge/Ka0s-WoW_Addon_Standard-yellow)](https://github.com/tusharsaxena/WowAddonStandards)
[![Tests](https://img.shields.io/badge/Tests-528%2F528_passing-green)](docs/automated-tests/RESULTS.md)

An item says +13 Intellect. Rating Master tells you what that means for the character
you're playing, right in the item's tooltip: on WoW Forever, about 195 mana and a bit of spell crit.
Under the item's text it adds up everything the item gives you and what you'd gain or lose by
wearing it instead of what you have on.

It picks the stats that suit your class and talents, so there's nothing to set up. If you'd rather
choose for yourself, nearly all of it can be changed under **Settings → AddOns → Ka0s Rating Master**,
or with `/rtm`.

Supports Retail and WoW Forever.

## Usage

### Getting started

Hover an item in your bags, at a vendor or on the character sheet, or click an item link in chat. The
first time you log in, a window lets you pick a skin. Choose one or just close it.

If you want the extra text only some of the time, **General visibility** on the General page can keep it to fights, or
to the time between them. `/rtm disable` switches the whole addon off and `/rtm enable` brings it back. The
minimap button opens the settings on a left-click, and a right-click gives you a short menu with the same on
and off switch.

### On the item's own lines

A line such as `+18 Agility` gets its worth to you after it in soft gray:
`+18 Agility +36 RAP, +0.34% ranged crit`. A rating gets its percentage. You see the results that matter most
to your build, in short names: HP is health, MP is mana, AP is attack power and RAP is ranged attack power. Hold
**Shift** for the rest. The items you wear, shown beside the one you're hovering, get the same notes.

The Stats page decides which results wait for Shift and which never show. The Item lines page turns the text off altogether.

### Colors for the stats

Every stat's name has a color of its own, and related stats share a family: Intellect and mana are blues, Stamina and health
are reds. What the item prints is bright. What Rating Master adds is softer, and so are the stats in the table that only
come from others. Numbers keep the color they had.

The Stat colors page has both colors of every stat, a switch for each place they're used, and a **Defaults** button.

On WoW Forever, EllesmereUI's Color Stats does something similar. If you have it on, Rating Master asks you once who should color the
item's own lines. Pick Rating Master and it shows you where EllesmereUI's is switched off, which you can skip.

### The comparison

Under the item's text is a table with the item's total for each stat and how much you'd gain or lose. At the
top it names the item you'd be taking off, as in `vs. Equipped  Albinofur Grips`. Rings, trinkets and
one-handers you can dual wield get a column for each of the two you wear, and once there's an upgrade figure
for both, `Best swap` names the one to replace. A two-hander is held against both your hands together. An
item your class can never use gets no table.

Hold **Shift** and the table grows, along with the text on the item's lines. You get the stats set to With Shift too, and a list of what couldn't be
counted, such as a proc or a set bonus you'd lose.

An effect you click, like a trinket's 30 seconds of Agility, isn't there all the time, so it gets its own line under the
table: `On use, 10% of the time: +66 RAP`. If you'd be taking one off, it says what you lose.

On the Summary page you can swap the table for bars or for two short lists of gains and losses, pick
Ctrl or Alt instead of Shift, or keep full detail on all the time. The game has its own list of
changes under the item you wear, and Rating Master takes that one off so you don't read the same thing twice.
The Comparison page brings it back.

### Your list of stats

The Stats page shows which stats the table lists and in what order. Drag a stat by its handle to move it,
and set each one to Always, With Shift or Never. With Shift keeps a stat out of the table and off the item's
lines until you hold the key. You start with a list made for your talent tree on WoW
Forever, or your specialization on Retail, and it changes along with you.

Once you edit a list it's yours, and each build keeps its own. **Back to the automatic list…** undoes
your edits for the build on show.

### The upgrade figure

At the top right of the table a badge says how big a step the item is: `Upgrade 2.4%`, `Downgrade 3.1%`, `No
change`, or `Empty slot`. With Pawn installed the figure comes from Pawn's scores. Without it, give each stat a
weight on the My weights tab of the Upgrade figure page, or paste a Pawn string there to fill them in. With
neither you get the table and no figure.

Use effects count towards the figure as an average over their cooldown. Turn that off with Count use effects.

### Test mode and skins

`/rtm test` lets you try the settings without hunting for the right item. It opens them with a preview beside
them, where a few made-up items change as you change the options. Closing the settings ends it, and so does a
fight. Type `/rtm test` again to turn it off yourself.

`/rtm skin` opens the skin picker. Press the eye in it to see each skin on the preview. **Apply** keeps your
pick, and closing the window without it puts everything back.

Everything else is under **Settings → AddOns → Ka0s Rating Master** (`/rtm` or `/rtm config`), and `/rtm help`
(or `/ratingmaster help`) lists every command.

## How the numbers are worked out

- Rating Master reads the stats off the item, enchant and gems included.
- It then asks the game what those stats do for your character at your level. Where the game has no answer, it uses
  the rules in Blizzard's own interface code. If neither knows, you don't get a number for it.
- On WoW Forever, talents and racial traits that always raise a stat are counted. On Retail they count only where the
  game's own answer already has them in it. Food, elixirs and other buffs don't add to an item's worth on either.
- For the change, it works out your totals with the new item and without the one you wear. The first 20 points of Stamina
  are worth less than the rest on WoW Forever, and Retail's ratings give less the more you have, so this isn't
  always a plain subtraction.
- The upgrade figure compares the two items' scores. It says nothing about your character as a whole.
- In a fight the game can hide your character's numbers. Rating Master then goes by the last ones it saw.

## FAQ

| Question | Answer |
| -------- | ------ |
| Why is there no table on an item I'm wearing? | There's nothing to compare it with. Turn on **Show on items you wear** on the Comparison page to see its totals. |
| Does it work with Pawn? | Yes. Pawn's own lines stay as they are, and its scores drive the upgrade figure. |
| Does it work with EllesmereUI's Color Stats? | Yes. You choose who colors the item's own lines, when you log in the first time or later on the Stat colors page. |
| Can I run it beside RatingBuster? | You can, but each stat is then explained twice. A chat line reminds you once per session. |
| Why isn't the upgrade figure the same as Pawn's? | Pawn leaves enchants out of the percentage it prints. Rating Master counts them, so the figure matches the table under it. |
| Why `/rtm` and not `/rm`? | `/rm` already opens Ka0s Range Master, and one addon shouldn't take another's command. |
| Does it work in other languages? | It reads items in your game's language. The text it adds is in English. |

## Troubleshooting

| Symptom | Fix |
| ------- | --- |
| Tooltips get no extra text at all | Type `/rtm enable`, then check that **General visibility** on the General page isn't set to Never. |
| There's no upgrade figure | It needs Pawn or your own weights. The Upgrade figure page says which one it's using right now. |
| The numbers look old after I swapped gear in a fight | They catch up when the fight ends. |
| Shift does nothing on a tooltip | Another addon wrote on it, or you're looking at a chat link in a fight. Hold Shift first, then hover or click. |
| Test mode won't start | Wait until you're out of combat. |
| Something looks wrong and I want to report it | Follow [Reporting a bug](#reporting-a-bug) below. |

## Reporting a bug

- Type `/rtm debug on` and reproduce the bug.
- Type `/rtm diagnostics`.
- If the debug window isn't open, open it with `/rtm debug`. Press **Copy**, copy the entire output, and include it with your bug report.

The report is added after the debug trace in the same window, so one copy carries both.

## Issues and feature requests

Bugs and feature requests are tracked at
[github.com/tusharsaxena/RatingMaster/issues](https://github.com/tusharsaxena/RatingMaster/issues).
Please file them there rather than in comments. That's where the project's whole to-do list
lives.

## Version History

| Version | Date | Highlights |
|---|---|---|
| 0.1.0 | Unreleased | - In development: the comparison in item tooltips, settings, commands, minimap button and skins |

## Credits

- Icons from [Open Iconic](https://github.com/iconic/open-iconic) by Waybury, MIT license.
