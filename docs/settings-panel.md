# Settings panel — Ka0s Rating Master

| Page | Covers |
|---|---|
| Ka0s Rating Master (landing) | The logo, the tagline and the slash commands |
| General | Master controls, the tool windows' fade and size, and the skin |
| Item lines | Whether an item's own lines get text |
| Stat colors | The colors of the stats' names on item lines and in the summary, and who gives them |
| Summary | The block at the bottom of an item tooltip: how it looks and what it shows |
| Stats | Which stats appear, in which order, and when, for each build of your class |
| Comparison | The items you wear: their own totals, and the game's own comparison lines |
| Upgrade figure | Where the figure comes from, and your own weights |
| Profiles | AceDB profiles |

## The tree

- **Ka0s Rating Master**: the landing page (options-ui-§5).
- **General**
  - *Master controls*, the frameless set (options-ui-§15): Enable Ka0s Rating Master, General visibility,
    Minimap button, Test mode, Debug console; then Reset all settings. No scale, opacity, lock or Reset
    position, because the addon's text is in the game's tooltips. Test mode opens the live preview.
  - *Window*: the fade of every window, and the size of the library's own (options-ui-§24).
  - *Skin*: the Appearance tab (source, skin, scope, font, texture, outline).
- **Item lines** (*General*): Show text on item lines, and a sentence with the short names, what the key for full
  detail adds, and where the key and the decimals are set.
- **Stat colors** (*General*): the three switches (the item's own stats, what each stat gives you, the summary), Amounts on
  item lines, and then each stat this client has with its color and its softer one side by side, by family. Stats on item lines
  colored by, with a button that shows how EllesmereUI's is turned off, is there only while EllesmereUI's Color Stats is on
  (`NS.Compat.EllesmereColors()`); the page looks again each time it is shown.
- **Summary** (*General*)
  - Show the summary, on its own at the top.
  - Look: Layout, Show, Full detail, Decimals.
  - What it shows: Heading, Upgrade figure, Hide stats that do not change, Say what is not counted. Mark estimates with ~
    is there only while a number can be an estimate (`NS.Converter.HasEstimates()`), and none can today.
- **Stats** (*General*): Stats for, Back to the automatic list…, and the list, a row per stat this client has: a handle,
  the name, where it comes from, and Always, With Shift or Never. The middle one says the key set as Full detail;
  it counts for the block and for the item's own lines.
- **Comparison** (*General*): Show on items you wear, Hide the game's own comparison lines. The second is there once the
  tooltip is hooked and the client has the lines (`NS.TipCompare.Available()`), so not after a login with the addon off
  until it is turned on.
- **Upgrade figure**
  - *General*: Source, Count use effects, and a line saying where the figure comes from right now.
  - *My weights*: Weights for, Clear these weights…, Import a Pawn string, and a slider per stat, in sections. Stats your
    class cannot use are left out until they have a weight.
- **Profiles**: AceDBOptions.

There is no Keybindings tab: the addon binds no key.

## How the feature pages work

- The rows are in `settings/PageRows.lua`, and `settings/ColorRows.lua` for Stat colors, the pages in `settings/Pages.lua`, the two bodies in `settings/StatsPage.lua`
  and `settings/WeightsPage.lua`, and the builds both of them offer in `settings/Builds.lua`.
- The tooltip reads its settings at each hover, so no row has an `onChange`. The live preview hears of every write through
  `SETTINGS_CHANGED` and is drawn again ([data-flow.md](data-flow.md), *Test mode*).
- A row that would do nothing right now is disabled, and its tooltip ends in the row it needs. Hide the game's own
  comparison lines is one: with the summary off, those lines are all there is, so they stay.
- `stats.lists` and `upgrade.weights` are `map` rows with no control of their own. Each edit writes a new table through
  `NS.SetByPath`. The first edit of a list stores all of it; going back takes it out, so the build follows the automatic
  list of whatever version it runs.
- Going back, clearing the weights, and Defaults on Stats and Upgrade figure ask first, and refuse in a fight both when
  pressed and when answered. Then the page is drawn again, since a list kept under your class alone is no longer a choice.
- The Stats rows are kept for the session. The first 16 are drawn at once and the rest a few a frame.

## Fixed by design

What a player can see, or the addon decides, that has no setting (options-ui-§27).

| Element | Where | Fixed value | Why | Re-open when | Ruled |
|---|---|---|---|---|---|
| Where the text goes | `modules/ItemTip.lua` `covered` | the tooltip under the pointer and the one opened from a chat link; the worn items beside them get the text on their lines alone | A client limit: any other tooltip belongs to the addon that made it | An addon asks for the block on its own tooltip | 2026-12-30 (builder's call) |
| The wait for an item still loading | `modules/ItemTip.lua` `WAIT`, `TRIES` | asked again every 0.3 seconds, 10 times | It covers the server's answer and has no player meaning | An item is seen with no block though it loaded | 2026-12-30 (builder's call) |
| When the client's strings are learned | `modules/ItemTip.lua` `WARM_AFTER`, `WARM_AGAIN`, `WARM_TIMES`; `modules/LineText.lua` `ROWS_A_STEP` | in the library's idle moment after the login, or 3 seconds after a later start; again 2 seconds later up to 3 times; 6 rows of the catalog a frame | A frame-budget value with no player meaning | The perf budgets change | 2026-12-30 (builder's call) |
| The widths of the block's columns | `modules/TipView.lua` `GEOMETRY`, `BADGE`, `CHAR` | as drawn for text of size 12, scaled with yours | Complex window geometry (options-ui-§25): a tooltip's own width may not be read | A smoke test finds text cut off or out of line | 2026-12-30 (builder's call) |
| How many results an item's line shows | `modules/TipLines.lua` `Build`; `modules/TipText.lua` `SHORT` | the ones your list sets to Always, in short names, and with the key those set to With Shift; the game wraps them | Everything at once was too long to read past | The owner asks for another length, or for full names | 2026-12-30 (owner) |
| What was not counted, the length of a Gain and lose line and of the heading | `modules/TipView.lua` `MOST_UNCOUNTED`, `PER_LINE`, `HEADING` | 6 lines; 40 letters; 44 letters, then a name goes on its own row | Complex window geometry: more would push the tooltip off a small screen | A player asks for the whole list | 2026-12-30 (builder's call) |
| The bars, the scale over them and the badge | `modules/TipBlock.lua` `BAR_HEIGHT`, `AXIS_HEIGHT`, `BADGE` | 9 and 14; the badge has text of 10 points, a height of 14, 5 at each end and corners of 4, as Search Master's | Complex window geometry: they fit inside one line of tooltip text, and the two badges match | The tooltip's text size can be chosen | 2026-12-30 (builder's call) |
| The live preview's size and place | `modules/Preview.lua` `WIDTH`, `PAD`, `GAP`, `dock` | at least 320 wide, 8 from the settings window, on its right or else its left; where you drag it is not kept | It belongs to the settings window and is docked again each time, so it cannot get lost | A player asks for it to stay where it was dragged | 2026-12-30 (builder's call) |
| The window that asks who colors the stats | `modules/ColorWindow.lua` `WIDTH`, `PAD`, `GAP`, `CHOICE_H`, `READ_EVERY` | 420 wide, as high as its words, opened in the middle; EllesmereUI's setting is read every 0.5 seconds while the steps are shown | It is seen once in a profile, and its place is not kept | The question gains a third choice | 2027-01-02 (builder's call) |
| The samples of the live preview | `modules/SampleItems.lua` | six made-up items, the same at every level | They have to show every case the block can draw | The block gains a case no sample shows | 2026-12-30 (builder's call) |
| The span of a weight | `settings/WeightsPage.lua` `LOW`, `HIGH`, `STEP` | -5 to 20 by 0.05; an imported weight past an end widens its slider | A wider span would make a step of 0.05 too fine to hit on a slider; an import is not held to it | A player's weight does not fit | 2026-12-30 (builder's call) |
| The rows of the list of stats | `settings/StatsPage.lua` `ROW_H`, `GAP`, `FIRST_ROWS` | 32 high, 2 apart; 16 at once and the rest a few a frame | Complex window geometry, and a frame budget | The list gains a compact mode | 2026-12-30 (builder's call) |
| The probe's records and waits | `modules/Probe.lua` `KEEP`, `COMBAT_DELAY`, `SHIFT_WINDOW`, `FILLS_KEPT` | 5 of each kind; 2 seconds into a fight; 1 second each side of the key; 50 fills | A tool for working on the addon, with no player meaning | The probe becomes a feature | 2026-12-30 (builder's call) |

No settings coverage pass (options-ui-§35) has run yet, so this register is the builder's draft for that pass to review.
