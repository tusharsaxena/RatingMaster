# Rating Master (Retail and Forever)

![Interface](https://img.shields.io/badge/Midnight-12.1.7-purple)
![Interface](https://img.shields.io/badge/Forever-1.60.1-brown)
<br>
[![License](https://img.shields.io/badge/License-MIT-orange)](LICENSE)
[![Standard](https://img.shields.io/badge/Ka0s-WoW_Addon_Standard-yellow)](https://github.com/tusharsaxena/WowAddonStandards)
[![Tests](https://img.shields.io/badge/Tests-381%2F381_passing-green)](docs/testing.md)

An item says +13 Intellect. Rating Master tells you what that means for the character
you're playing, right in the item's tooltip, and what you'd gain or lose by wearing it.

Version 0.1.0 is still in development. The notes on an item's own lines and the comparison under
them are in. So are the settings for all of it.

Supports Retail and WoW Forever.

## Screenshots

None yet. They come with the first release.

## Usage

### In the tooltip

Hover an item. A line such as `+13 Intellect` says what that's worth to you, in yellow after the stat: at most two
results, or all of them while you hold **Shift**. The items you wear, shown beside it, get the same notes.

Under the item's text you see what it gives your character, and what changes against the item you wear in
that slot. Two rings, trinkets or one-handers get a column each. Hold **Shift** for every stat, where each number
comes from and what couldn't be counted.

The game writes its own list of changes under the item you wear. Rating Master takes that list off, so you don't read the
same thing twice. The rest of that tooltip stays.

### Commands

`/rtm` opens the settings, and `/ratingmaster` does the same. `/rtm help` lists every command.

`/rm` isn't one of them. That belongs to Ka0s Range Master.

### Settings

Everything is under **Settings → AddOns → Ka0s Rating Master**, and a change shows on the next item you hover.

- **General**: turn the addon off, hide the minimap button, or pick a skin. **General visibility** decides when tooltips
  get the extra text, such as only out of combat.
- **Item lines**: the notes on an item's own lines, and how many results fit on one.
- **Summary**: the block under the item. Pick a table, bars or two short lists, the key for full detail, and what the block
  says.
- **Stats**: drag the stats into your order and set each one to Always, With Shift or Never. You start with a list for your
  class and talents, and one button takes you back to it.
- **Comparison**: totals for items you're wearing, and whether the game's own comparison lines stay hidden.
- **Upgrade figure**: take it from Pawn or from your own weights. You can paste a Pawn string to fill those in.

Type `/rtm test` to try things out without an item. It opens the settings with a preview beside them, where a few made-up
items change as you change the options. Closing the settings ends it, and so does a fight.

### Minimap button

Left-click opens the settings. Right-click gives you a short menu to turn the addon or test mode on and off.

## How Rating Master works

The numbers come from the game itself wherever it can answer, because that stays right after a patch.
Where it can't, a published formula fills in and the number gets a `~` so you know it's an estimate. If
neither has an answer, the line is left out.

## FAQ

| Question | Answer |
| -------- | ------ |
| Why does an item I'm wearing show nothing? | There is nothing to compare it with. Turn on **Show on items you wear** on the Comparison page to see its totals. |
| Why `/rtm` and not `/rm`? | `/rm` already opens Ka0s Range Master, and one addon shouldn't take another's command. |
| Does it work with Pawn? | Yes. Rating Master leaves Pawn's lines alone and uses its scores to say how big an upgrade is. |

## Troubleshooting

| Symptom | Fix |
| ------- | --- |
| A command says the addon is off | Type `/rtm enable`. |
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
