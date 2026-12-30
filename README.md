# Rating Master (Retail and Forever)

![Interface](https://img.shields.io/badge/Midnight-12.1.7-purple)
![Interface](https://img.shields.io/badge/Forever-1.60.1-brown)
<br>
[![License](https://img.shields.io/badge/License-MIT-orange)](LICENSE)
[![Standard](https://img.shields.io/badge/Ka0s-WoW_Addon_Standard-yellow)](https://github.com/tusharsaxena/WowAddonStandards)
[![Tests](https://img.shields.io/badge/Tests-165%2F165_passing-green)](docs/testing.md)

An item says +13 Intellect. Rating Master is being built to tell you what that means for the character
you're playing, right in the item's tooltip, and what you'd gain or lose by wearing it.

It isn't there yet. Version 0.1.0 is in development, and what you can install today is the groundwork:
settings, commands and the minimap button. Your tooltips look the same as before.

Supports Retail and WoW Forever.

## Screenshots

None yet. There is nothing on screen worth a picture until the tooltips are in.

## Usage

### Commands

`/rtm` opens the settings, and `/ratingmaster` does the same. `/rtm help` lists every command.

`/rm` isn't one of them. That belongs to Ka0s Range Master.

### Settings

Everything is under **Settings → AddOns → Ka0s Rating Master**. The General page works now: turn the addon
off, hide the minimap button, or pick a skin. **General visibility** will decide when tooltips get the extra
text, such as only out of combat.

Item lines, Summary, Stats, Comparison and Upgrade figure are there so you can see where things are going.
They have nothing to set yet.

### Minimap button

Left-click opens the settings. Right-click gives you a short menu to turn the addon or test mode on and off.

## How Rating Master works

The numbers will come from the game itself wherever it can answer, because that stays right after a patch.
Where it can't, a published formula fills in and the number gets a `~` so you know it's an estimate. If
neither has an answer, the line is left out.

## FAQ

| Question | Answer |
| -------- | ------ |
| Why don't my tooltips show anything new? | That part hasn't been built yet. This version only has the settings around it. |
| Why `/rtm` and not `/rm`? | `/rm` already opens Ka0s Range Master, and one addon shouldn't take another's command. |
| Will it work with Pawn? | That's the plan. Rating Master will leave Pawn's lines alone, and can use its scores to say how big an upgrade is. |

## Troubleshooting

| Symptom | Fix |
| ------- | --- |
| A command says the addon is off | Type `/rtm enable`. |
| Test mode doesn't show anything | It has nothing to show in this version. |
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
| 0.1.0 | Unreleased | - In development: settings, commands, minimap button and skins, with nothing in tooltips yet |

## Credits

- Icons from [Open Iconic](https://github.com/iconic/open-iconic) by Waybury, MIT license.
