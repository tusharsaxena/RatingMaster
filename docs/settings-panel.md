# Settings panel — Ka0s Rating Master

| Page | Covers |
|---|---|
| Ka0s Rating Master (landing) | The logo, the tagline and the slash commands |
| General | Master controls, the tool windows' fade and size, and the skin |
| Item lines | Text after a stat on the item's own lines (a shell) |
| Summary | The block at the bottom of an item tooltip (a shell) |
| Stats | Which stats appear, in which order, and when (a shell) |
| Comparison | What an item is compared against (a shell) |
| Upgrade figure | The figure that says how much better or worse an item is (a shell) |
| Profiles | AceDB profiles |

## The tree

- **Ka0s Rating Master**: the landing page (options-ui-§5).
- **General**
  - *Master controls*, the frameless set (options-ui-§15): Enable Ka0s Rating Master, General visibility,
    Minimap button, Test mode, Debug console; then Reset all settings. No scale, opacity, lock or Reset
    position, because the addon has no frame.
  - *Window*: the fade and size of the library's own windows (options-ui-§24).
  - *Skin*: the Appearance tab (source, skin, scope, font, texture, outline).
- **Item lines, Summary, Stats, Comparison, Upgrade figure**: one *General* tab each, with a sentence saying
  what the page is for and that there is nothing to set yet (`settings/Pages.lua`).
- **Profiles**: AceDBOptions.

There is no Keybindings tab: the addon binds no key.
