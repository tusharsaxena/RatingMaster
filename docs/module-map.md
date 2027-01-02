# Module map — Ka0s Rating Master

Every non-vendored file, in TOC load order (`RatingMaster.toc`). The folder order is `libs` → `locales` →
`core` → `defaults` → `modules` → `settings` (layout-§1).

| File | Responsibility |
|---|---|
| `locales/enUS.lua` | `NS.L` and its key-on-miss fallback; every routed string |
| `core/Namespace.lua` | Version, chat prefix, `NS.Print`'s early form, the LibKa0s-missing line |
| `core/Compat.lua` | The client questions, the secret guard and the combat read |
| `core/CompatStats.lua` | The stat, item and tooltip reads, each safe where the client lacks the function; what is assumed about `GetItemStats` |
| `core/CompatPawn.lua` | Pawn: whether it is ready, your scale, an item's value with enchants and gems; your talent tree and role |
| `core/CompatTooltip.lua` | A tooltip's link, a line's text, whether it refills itself, the modifier keys, digit grouping, the text size, the room beside a window |
| `core/CompatCompare.lua` | The game's own item comparison: the hook, the changes it wrote, its words; what is assumed about how it writes them |
| `core/MediaSetup.lua` | `NS.Icon`, `NS.MediaBackground` and `NS.MediaFont` over LibKa0s-Media-1.0 |
| `core/Constants.lua` | Brand, fonts, logo paths, the minimap row's path, the live preview's layers |
| `core/State.lua` | Session-only state: the debug flag and test mode |
| `core/EnvSetup.lua` | LibKa0s-Env-1.0: the client's metadata reads |
| `core/CoreSetup.lua` | LibKa0s-Core-1.0: the printer, the SafeRegister family, the window edge, the close button |
| `core/SkinSetup.lua` | The skin owner: the stored choice, the picker, the `skin` verb, the gain and loss colors |
| `core/Bus.lua` | `NS.MSG` (strict) and the bus targets |
| `core/WidgetsSetup.lua` | LibKa0s-Widgets-1.0: the fade the windows read, the test strip, the title bar's marks, and the drag list |
| `core/LifecycleSetup.lua` | LibKa0s-Lifecycle-1.0: the holds (`disabled`, `perf`) |
| `core/PerfSetup.lua` | LibKa0s-Perf-1.0: `/rtm perf` and its three buckets |
| `core/DebugLogSetup.lua` | LibKa0s-DebugLog-1.0: the console and `/rtm diagnostics` |
| `core/RatingMaster.lua` | The AceAddon: `OnInitialize`, `OnEnable`, the stand-down and stand-up, test mode, `NS.MayShow` |
| `core/Database.lua` | AceDB and the migration runner (`SCHEMA_VERSION` 1) |
| `core/LauncherSetup.lua` | LibKa0s-Launcher-1.0: the broker object and the minimap button |
| `defaults/StatPalette.lua` | The bright and the softer color of every stat, by family, and the amounts' green and red |
| `defaults/Profile.lua` | The defaults tree, the only place a default is written |
| `defaults/Catalog.lua` | Every stat: key, group, format, clients, label, and the client keys and strings that name it |
| `defaults/Formulas_Forever.lua` | The conversions Blizzard's Forever character sheet does itself, with their source |
| `defaults/Talents_Forever.lua` | The Forever talents and racial traits that raise a stat or turn one into another, a source per row |
| `defaults/Proficiency.lua` | Which class can ever use which armor and weapon, per client, with its source |
| `defaults/StatLists.lua` | Which results each class and build sees, in what order and when; your edited list in its place |
| `defaults/UseEffects.lua` | The "Use:" effects that raise a stat for a while, by spell: seconds, cooldown and stats, per client |
| `modules/LineText.lua` | What a tooltip line says, told by the client's own strings |
| `modules/UseEffect.lua` | What a "Use:" line gives while it is up, for how much of the time, and the average of several |
| `modules/Reader.lua` | An item link in, its stats and what was not counted out |
| `modules/Context.lua` | Your character's values as last read in plain numbers, and the signature that says when they changed |
| `modules/Converter.lua` | Stats and a character in, results out: health, crit, attack power and so on |
| `modules/Comparer.lua` | An item against what you wear in its slot: the swaps it allows and what each changes |
| `modules/Score.lua` | The upgrade figure, from Pawn or your own weights, and the reading of a Pawn scale string |
| `modules/Answer.lua` | A link through the whole pipeline, kept until your gear, talents, level, weights or its source change |
| `modules/TipText.lua` | The numbers and words the tooltip is written in, and the names of what an item is compared with |
| `modules/StatColors.lua` | The names of stats in their colors: whose turn it is, a line's names and amount, what an item prints itself |
| `modules/TipView.lua` | An answer made into the block's lines: three layouts, two columns, full detail, what was not counted |
| `modules/TipLines.lua` | The text after a stat on an item's own lines |
| `modules/TipBlock.lua` | Draws those lines on a tooltip, with the hung column, badge and bars |
| `modules/ItemTip.lua` | The item tooltip hook: when the lines and the block are written, the key, an item still loading |
| `modules/TipCompare.lua` | Takes the game's own changes and their key hint off the worn items' tooltips |
| `modules/SampleItems.lua` | The live preview's made-up items, and their answers for your character |
| `modules/Preview.lua` | The live preview beside the settings: what test mode shows |
| `modules/ColorWindow.lua` | The window that asks who colors the stats, and the steps to turn EllesmereUI's coloring off |
| `modules/ColorQuestion.lua` | When that is asked: once in a profile, after a login and the skin picker, never in a fight |
| `modules/Diagnostics.lua` | This addon's sections of the diagnostics report |
| `modules/Probe.lua` | `/rtm probe`, `probe combat`, `probe shift`: arming, cleaning values, saving |
| `modules/ProbeSections.lua` | What the probe reads: talents, functions, sheet, items, comparison, strings |
| `settings/Schema.lua` | The schema instance and the one write seam |
| `settings/Slash.lua` | `NS.COMMANDS` and the dispatcher |
| `settings/OptionsSetup.lua` | LibKa0s-Options-1.0's instance and the landing page |
| `settings/General.lua` | The General page: Master controls, Window, Skin |
| `settings/Builds.lua` | The builds of your class, the line of a page that picks one, and the question before something you made is lost |
| `settings/PageRows.lua` | The rows of the feature pages, but Stat colors |
| `settings/ColorRows.lua` | The rows of the Stat colors page |
| `settings/StatsPage.lua` | The Stats page: the drag list, its edits and the way back to the automatic list |
| `settings/WeightsPage.lua` | The My weights tab, the Pawn import, and the line saying where the figure comes from |
| `settings/Pages.lua` | The six feature pages: their tabs, their Defaults, and a redraw when your build or EllesmereUI's coloring changed |
| `settings/Profiles.lua` | The Profiles page (AceDBOptions) |

## Per-client features

| Feature | Retail | WoW Forever | Declared in |
|---|---|---|---|
| Spirit, regen, hit, ranged crit, expertise, weapon skill, the spell stats, defense, block value and resistances | no | yes | `clients` on each row of `defaults/Catalog.lua` |
| Mastery, versatility, leech, avoidance and speed | yes | no | the same |
| Talents and racial traits counted, the first 20 points, Agility to crit and armor, Strength to block value | no | yes | `NS.Formulas_Forever`, handed over by `modules/Context.lua` |
| The talent tree that names your build; Retail uses the specialization | no | yes | the same |
| Specialization, mastery's factor, the health modifier | yes | no | the same: read when there is no formula table |
| Bows, guns and wands in the main hand; Titan's Grip | yes | no | the same: `modules/Comparer.lua` asks for the formula table |
| Which armor and weapons a class can use | its own table | its own table | `NS.Proficiency`, by `Compat.ClientKey()` |
| The default stat lists | by specialization's main attribute | by talent tree | `defaults/StatLists.lua` asks for the formula table |
| Everything else | yes | yes | nowhere |
