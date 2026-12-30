# Settings panel — Ka0s Rating Master

| Page | Covers |
|---|---|
| Ka0s Rating Master (landing) | The logo, the tagline and the slash commands |
| General | Master controls, the tool windows' fade and size, and the skin |
| Item lines | Whether an item's own lines get text, and how much |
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
- **Item lines** (*General*): Show text on item lines, Maximum results on a line, and a sentence saying where the key
  and the decimals are set.
- **Summary** (*General*)
  - Show the summary, on its own at the top.
  - Look: Layout, Show, Full detail, Decimals.
  - What it shows: Heading, Upgrade figure, Hide stats that do not change, Say what is not counted. Mark estimates with ~
    is there only while a number can be an estimate (`NS.Converter.HasEstimates()`), and none can today.
- **Stats** (*General*): Stats for, Back to the automatic list…, and the list, a row per stat this client has: a handle,
  the name, where it comes from, and Always, With Shift or Never. The middle one says the key set as Full detail.
- **Comparison** (*General*): Show on items you wear, Hide the game's own comparison lines. The second is there once the
  tooltip is hooked and the client has the lines (`NS.TipCompare.Available()`), so not after a login with the addon off
  until it is turned on.
- **Upgrade figure**
  - *General*: Source, and a line saying where the figure comes from right now.
  - *My weights*: Weights for, Clear these weights…, Import a Pawn string, and a slider per stat, in sections. Stats your
    class cannot use are left out until they have a weight.
- **Profiles**: AceDBOptions.

There is no Keybindings tab: the addon binds no key.

## How the feature pages work

- The rows are in `settings/PageRows.lua`, the pages in `settings/Pages.lua`, the two bodies in `settings/StatsPage.lua`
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
