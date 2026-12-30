# Smoke tests — Ka0s Rating Master

The in-client checks the headless suite cannot make. Run them on a clean `/reload`, with debug logging off
unless a check says to turn it on (`/rtm debug on`). Record each result on its `Result:` line with the date,
the client build and pass or fail (and what was seen when it failed). IDs are `<THEME>-<n>`: a new check
takes the next free number in its theme, and a retired number is never reused. These checks are the owner's
to run; an agent never marks one passed.

Each check names its client after its title. `Client: both.` means run it on Retail and on WoW Forever and
record each on its own `Result:` line.

## Index

| ID range | Theme | What it covers |
|---|---|---|
| INSTALL-1..2 | [Install](#install) | Load, reload, the logo, the first-run skin picker |
| SLASH-1..3 | [Slash](#slash) | `/rtm` and `/ratingmaster`, `/rm` left to Range Master, `/rtm probe` |
| PANEL-1..10 | [Settings panel](#settings-panel) | The seven pages, Master controls, Reset all settings, the summary's rows, the list of stats, your own weights |
| TIP-1..9 | [The tooltip block](#the-tooltip-block) | The table, the badge, Shift, two places, other addons, loading, combat |
| LINE-1..4 | [Text on item lines](#text-on-item-lines) | What a stat gives, Shift, the worn items, another language |
| GAME-1..4 | [The game's own changes](#the-games-own-changes) | Gone under the worn item, two places, the key hint, a fight |
| PREV-1..6 | [The live preview](#the-live-preview) | Test mode's preview beside the settings, its samples, what it follows, its place, a fight |
| STATE-1..2 | [State](#state) | Off and on again, test mode and combat |
| LAUNCH-1 | [Launcher](#launcher) | The minimap button and its menu |
| SKIN-1 | [Skin](#skin) | The skin on the settings and the debug console |
| DIAG-1 | [Diagnostics](#diagnostics) | The report |
| DEGRADED-1 | [Degraded](#degraded) | An install without LibKa0s |
| LOC-1 | [Non-English client](#non-english-client) | What a deDE or frFR client changes |

## Install

**INSTALL-1. Load and reload.** Client: both. Log in with only Rating Master and a bug catcher enabled, then
`/reload` → no Lua error either time; the AddOns list shows **Ka0s Rating Master**, version 0.1.0, not marked
out of date, with the shield logo.

- Result (Retail):
- Result (WoW Forever):

**INSTALL-2. The first-run skin picker.** Client: both. On a profile that never ran the addon, log in → the
skin picker opens, and the settings do not. Close it and `/reload` → it does not open again.

- Result (Retail):
- Result (WoW Forever):

## Slash

**SLASH-1. The two commands.** Client: both. Type `/rtm help`, then `/ratingmaster help` → the same list, each
line starting with a cyan `[RTM]`. Type `/rtm` alone → the settings open.

- Result (Retail):
- Result (WoW Forever):

**SLASH-2. `/rm` stays Range Master's.** Client: both. With Ka0s Range Master enabled too, type `/rm` → Range
Master answers. With it disabled, type `/rm` → Rating Master does not answer.

- Result (Retail):
- Result (WoW Forever):

**SLASH-3. The probe.** Client: both. Follow the steps at the top of [forever-probes.md](forever-probes.md) or
[retail-probes.md](retail-probes.md) → every step prints the line it names, with no Lua error.

- Result (Retail):
- Result (WoW Forever):

## Settings panel

**PANEL-1. The seven pages.** Client: both. Open the settings → under Ka0s Rating Master: General, Item lines,
Summary, Stats, Comparison, Upgrade figure, Profiles, in that order. Open each one → its
controls are there, nothing runs into anything else or past the right edge, and no Lua error.

- Result (Retail):
- Result (WoW Forever):

**PANEL-2. Master controls.** Client: both. General → Master controls has Enable, General visibility, Minimap
button, Test mode, Debug console and Reset all settings, and no scale, opacity, lock or Reset position. The
tabs are Master controls, Window and Skin.

- Result (Retail):
- Result (WoW Forever):

**PANEL-3. Reset all settings.** Client: both. Set General visibility to Never, press Reset all settings and
confirm → it reads Always again.

- Result (Retail):
- Result (WoW Forever):

**PANEL-4. Item lines.** Client: both. Hover an item with Agility or Intellect. Set Maximum results on a line to 1 → one
result in yellow after the stat. Untick Show text on item lines → none, and the slider goes gray.

- Result (Retail):
- Result (WoW Forever):

**PANEL-5. The summary's rows.** Client: both. On Summary, change Layout, Show, Full detail and Decimals and tick or untick
each box under What it shows, hovering an item after each → the block follows at once. With Layout on Bars, Show is gray.
Untick Show the summary → the block is gone, the other rows go gray and the game's own lines come back under the worn item.

- Result (Retail):
- Result (WoW Forever):

**PANEL-6. The list of stats.** Client: both. On Stats, Stats for names your build with "(chosen for you)". Scroll to the
bottom → every row is drawn. Drag the third stat to the top by its handle → it lands there, and it is the first row of the
block. Set it to Never → its row dims and the block leaves it out. Set Full detail to Alt on Summary and come back → the
menus say With Alt.

- Result (Retail):
- Result (WoW Forever):

**PANEL-7. Back to the automatic list.** Client: both. After PANEL-6 press Back to the automatic list… → it asks, naming your
build. No → nothing changes. Press it again, Yes → the first order is back and the button is gray.

- Result (Retail):
- Result (WoW Forever):

**PANEL-8. Another build.** Client: both. Pick another build under Stats for and change a row → your own tooltip stays as it
was. Close the settings, change your specialization or talents to that build, and open Stats → it is the one chosen for you,
with the change in it.

- Result (Retail):
- Result (WoW Forever):

**PANEL-9. Comparison.** Client: both. Tick Show on items you wear and hover a worn item on the character sheet → its
totals. Untick Hide the game's own comparison lines → they are back under the worn item, beside the next item you hover.

- Result (Retail):
- Result (WoW Forever):

**PANEL-10. Your own weights.** Client: both. On Upgrade figure set Source to My weights → the line under it says there is no
figure yet. On My weights give your main attribute a weight of 1 and hover an item → the badge has a percentage. Paste a
Pawn string and press Enter → chat names the scale and what was left out, and the sliders show it. Clear these weights… asks,
and Yes sets them back to 0. With Source on Pawn the sliders are gray.

- Result (Retail):
- Result (WoW Forever):

## The tooltip block

**TIP-1. The table.** Client: both. Hover a chest or helmet in your bags that you do not wear → under the item's text: a thin line, **Rating Master**, what it is compared with, then a row per stat with **This item** and **Change** in straight columns. More is green, less is red, `0` is white. No column runs into another, at UI scale 0.65 and at 1.

- Result (Retail):
- Result (WoW Forever):

**TIP-2. The numbers.** Client: both. Note Health, Mana and one critical strike chance on the character sheet, equip the item from TIP-1 and look again → each moved by what **Change** said.

- Result (Retail):
- Result (WoW Forever):

**TIP-3. The badge.** Client: both. With Pawn on, hover an upgrade and a downgrade → a green **Upgrade** or red **Downgrade** badge at the right of the heading, with rounded corners and words you can read.

- Result (Retail):
- Result (WoW Forever):

**TIP-4. Shift.** Client: both. Hold Shift over a bag item, then over an item link in chat, and let go → full detail appears and goes each time: more stats, where each comes from, and **Not counted** when the item has such an effect. No Lua error, in or out of combat.

- Result (Retail):
- Result (WoW Forever):

**TIP-5. Two places.** Client: both. Hover a ring, a trinket, and a one-hander while you hold two → one column for each. Hover a two-hander while you hold two items → it is against both together.

- Result (Retail):
- Result (WoW Forever):

**TIP-6. Beside other addons.** Client: both. With Pawn, Search Master and another tooltip addon on, hover twenty bag items quickly → one block on each, no leftover badge or number on the next tooltip, and no flicker.

- Result (Retail):
- Result (WoW Forever):

**TIP-7. An item not seen before.** Client: both. Right after a restart, click an item link in chat for an item you have never seen → the block appears within a second or two by itself.

- Result (Retail):
- Result (WoW Forever):

**TIP-8. A dungeon fight.** Client: both. Hover items during a boss fight → a block or none, and never a Lua error or a "blocked action" message.

- Result (Retail):
- Result (WoW Forever):

**TIP-9. Another addon's own lines.** Client: both. Hover an item in Loot History's window, or a gear cell on Better Who's card, then press and let go of Shift → the addon's own lines under the item stay, and the tooltip does not change. Hold Shift first and then hover → full detail, with those lines too.

- Result (Retail):
- Result (WoW Forever):

## Text on item lines

**LINE-1. After the stat.** Client: both. Hover an item with an attribute → yellow text in brackets after it, such as `+13 Intellect (+195 mana, +0.22% spell crit)`, two results at most. On Retail a line such as `+500 Haste` ends in its percentage. Leave and hover again → the text is there once, and the tooltip is wide enough for it.

- Result (Retail):
- Result (WoW Forever):

**LINE-2. The same numbers.** Client: both. On an item without an enchant, compare a line's text with **This item** in the block → the same figure for the same stat.

- Result (Retail):
- Result (WoW Forever):

**LINE-3. Shift and the worn items.** Client: both. Hold Shift over a bag item → its lines show every result, a long one over two or more rows with nothing overlapping, and the worn item's tooltip beside it has the yellow text and no block. Do the same in a fight → no Lua error and no "blocked action" message.

- Result (Retail):
- Result (WoW Forever):

**LINE-4. Another language.** Client: both. On a client that is not English, hover the item from LINE-1 → its stats get the text too. The words in the brackets are English.

- Result (Retail):
- Result (WoW Forever):

## The game's own changes

**GAME-1. Gone, and nothing else.** Client: both. Hover a bag item with a worn one beside it (hold Shift if it does not show) → the worn item's tooltip has all its own text and no **If you replace this item, the following stat changes will occur:** nor anything under it. It ends right after its last line, with no tall empty space, and does not flicker while you hold still. `/rtm diagnostics` → on the `game lines` line, `found` and `hidden` are the same number and not 0.

- Result (Retail):
- Result (WoW Forever):

**GAME-2. Two places.** Client: both. Hover a ring with two worn, and a two-hander with two weapons in hand → no such lines under either worn item.

- Result (Retail):
- Result (WoW Forever):

**GAME-3. The key hint.** Client: Retail, or WoW Forever if it offers it. Hover a one-hander with two or more others for the other hand in your bags → no line about the key that cycles through them, and the key still cycles.

- Result (Retail):
- Result (WoW Forever):

**GAME-4. A fight.** Client: both. Do GAME-1 while fighting, in the open and in a dungeon → the lines are gone or all there, and never a Lua error or a "blocked action" message. The bag, character sheet and item links still work after.

- Result (Retail):
- Result (WoW Forever):

## The live preview

**PREV-1. It opens with the settings.** Client: both. With the settings closed, type `/rtm test` → the settings open at
Summary, a window called "Rating Master · Live preview" stands beside them with a "Test mode" strip under its title, and one
chat line says where it is. Close the settings, by their button and by Escape → the preview goes too, and `/rtm test`
opens both again.

- Result (Retail):
- Result (WoW Forever):

**PREV-2. The samples.** Client: both. Press Chest, Ring, Two-hander, Trinket, Cloak and Worn, each with Normal and With
Shift → an upgrade, two rings side by side, a downgrade, an empty slot, no change, and an item you wear. The figures and
badge sit in line, no text is cut off or outside the tooltip's edge, and the window fits round it. The points suit your class.

- Result (Retail):
- Result (WoW Forever):

**PREV-3. It follows the settings.** Client: both. With the preview up, change the layout, the decimals, the heading, the
results on a line, move a stat to Never, and drag a weight → the preview changes each time, at once. Press Defaults on a
page, and switch profile → it follows. Change specialization or talents → its numbers settle
on the new ones by themselves within a second. Change the skin → its frame and colors change.

- Result (Retail):
- Result (WoW Forever):

**PREV-4. Its place.** Client: both. Drag the settings window about → the preview goes with it. Move the settings to
the right edge and run `/rtm test` twice → the preview opens at the left. Try a large UI scale → it stays on the screen and
covers no setting. Drag it by its title bar → it moves, and is docked again the next time.

- Result (Retail):
- Result (WoW Forever):

**PREV-5. Turning it off.** Client: both. Turn test mode off by the preview's close mark, a right-click on its strip, the
Test mode checkbox and the minimap menu → the preview goes each time, the settings stay, and the checkbox agrees. Press
Alt-Z twice with it up → it comes back as it was, the tooltip filled.

- Result (Retail):
- Result (WoW Forever):

**PREV-6. The skin picker.** Client: both. `/rtm skin` → the picker alone. Press its eye → the settings open with the preview
beside them. Close the picker → the preview goes. Pick a skin with the eye on → the preview wears it.

- Result (Retail):
- Result (WoW Forever):

## State

**STATE-1. Off and on again.** Client: both. `/rtm disable`, then `/rtm test` → one line saying the addon is off
and how to turn it on. `/rtm enable`, then `/rtm test` → it answers.

- Result (Retail):
- Result (WoW Forever):

**STATE-2. Test mode and combat.** Client: both. Turn test mode on and enter combat → the preview closes and the Test mode
checkbox is unticked afterwards, with no "blocked action" message. In combat, `/rtm test` → "Test mode cannot start in combat."
and nothing opens.

- Result (Retail):
- Result (WoW Forever):

## Launcher

**LAUNCH-1. The minimap button.** Client: both. Left-click → the settings open. Right-click → a menu with Enabled
and Test mode as its two checkboxes, each doing what it says. Untick Minimap button in the settings → it goes.

- Result (Retail):
- Result (WoW Forever):

## Skin

**SKIN-1. The skin.** Client: both. `/rtm skin`, pick another skin with the debug console open → the console
changes at once. Untick Ignore settings panel → the settings pages wear it too.

- Result (Retail):
- Result (WoW Forever):

## Diagnostics

**DIAG-1. The report.** Client: both. `/rtm diagnostics` → the debug console opens on a report between a start and
an end marker, with the right client on its `client=` line, and Copy holds all of it.

- Result (Retail):
- Result (WoW Forever):

## Degraded

**DEGRADED-1. Without LibKa0s.** Client: both. Rename `libs/LibKa0s` and log in → no Lua error, and `/rtm version`
answers after one line saying the library is missing. Put the folder back.

- Result (Retail):
- Result (WoW Forever):

## Non-English client

**LOC-1. A deDE or frFR client.** Client: both. Item lines are matched by the client's own strings (LINE-4), and this
addon's strings are English through `NS.L`. `/reload`, run `/rtm help` and `/rtm diagnostics` → English text, no Lua error,
and no stray `%s` or `%d`.

- Result (Retail):
- Result (WoW Forever):

## Pending sign-off

Every check above is waiting for its first run.
