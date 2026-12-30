# Module map — Ka0s Rating Master

Every non-vendored file, in TOC load order (`RatingMaster.toc`). The folder order is `libs` → `locales` →
`core` → `defaults` → `modules` → `settings` (layout-§1).

| File | Responsibility |
|---|---|
| `locales/enUS.lua` | `NS.L` and its key-on-miss fallback; every routed string |
| `core/Namespace.lua` | Version, chat prefix, `NS.Print`'s early form, the LibKa0s-missing line |
| `core/Compat.lua` | The client questions, the secret guard and the combat read |
| `core/CompatStats.lua` | The stat, item and tooltip reads, each safe where the client lacks the function |
| `core/MediaSetup.lua` | `NS.Icon` and `NS.MediaFont` over LibKa0s-Media-1.0 |
| `core/Constants.lua` | Brand, fonts, logo paths, the minimap row's path |
| `core/State.lua` | Session-only state: the debug flag and test mode |
| `core/EnvSetup.lua` | LibKa0s-Env-1.0: the client's metadata reads |
| `core/CoreSetup.lua` | LibKa0s-Core-1.0: the printer, the SafeRegister family, the window edge, the close button |
| `core/SkinSetup.lua` | The skin owner: the stored choice, the picker, the `skin` verb |
| `core/Bus.lua` | `NS.MSG` (strict) and the bus targets |
| `core/WidgetsSetup.lua` | LibKa0s-Widgets-1.0: the fade the library's windows read |
| `core/LifecycleSetup.lua` | LibKa0s-Lifecycle-1.0: the holds (`disabled`, `perf`) |
| `core/PerfSetup.lua` | LibKa0s-Perf-1.0: `/rtm perf`; no bucket declared yet |
| `core/DebugLogSetup.lua` | LibKa0s-DebugLog-1.0: the console and `/rtm diagnostics` |
| `core/RatingMaster.lua` | The AceAddon: `OnInitialize`, `OnEnable`, the stand-down and stand-up, test mode, `NS.MayShow` |
| `core/Database.lua` | AceDB and the migration runner (`SCHEMA_VERSION` 1) |
| `core/LauncherSetup.lua` | LibKa0s-Launcher-1.0: the broker object and the minimap button |
| `defaults/Profile.lua` | The defaults tree, the only place a default is written |
| `modules/Diagnostics.lua` | This addon's sections of the diagnostics report |
| `modules/Probe.lua` | `/rtm probe`, `probe combat`, `probe shift`: arming, cleaning values, saving |
| `modules/ProbeSections.lua` | What the probe reads: talents, functions, sheet, items, comparison, strings |
| `settings/Schema.lua` | The schema instance and the one write seam |
| `settings/Slash.lua` | `NS.COMMANDS` and the dispatcher |
| `settings/OptionsSetup.lua` | LibKa0s-Options-1.0's instance and the landing page |
| `settings/General.lua` | The General page: Master controls, Window, Skin |
| `settings/Pages.lua` | The five feature pages, shells for now |
| `settings/Profiles.lua` | The Profiles page (AceDBOptions) |

## Per-client features

| Feature | Retail | WoW Forever | Declared in |
|---|---|---|---|
| Every feature in this scaffold | yes | yes | nowhere: nothing differs yet |
