# Slash dispatch — Ka0s Rating Master

`/rtm` and `/ratingmaster` reach one LibKa0s-Slash-1.0 dispatcher over `NS.COMMANDS`
(`settings/Slash.lua`). The bare command opens the settings panel. The dispatcher's own refusals are
`[Cmd]` lines in the debug console.

Never `/rm`: that is Ka0s Range Master's, and `tests/test_slash.lua` holds this addon to leaving it alone.

| Verb | Handler | While disabled |
|---|---|---|
| `help` | the library's help | answers |
| `config` | `NS.OpenOptionsPanel` | answers |
| `skin` | `NS.RunSkinVerb` | refused (one line) |
| `test` | `NS.ToggleTestMode`, which opens the live preview beside the settings, then a line saying so | refused |
| `enable` / `disable` | `NS.SetByPath("enabled", ...)` then the echo | answers |
| `list` / `get` / `set` / `reset` | the library's schema CLI | answers |
| `resetall` | the confirmation popup, then the profile reset | answers |
| `debug` | `DebugVerb` (`diagnostics`, `on`, `off`), else the console toggle | answers |
| `diagnostics` | `NS.DebugLog:RunDiagnostics` | answers |
| `perf` | `NS.Perf.OnCommand` | answers |
| `probe` | `NS.Probe.Verb` (nothing, `combat` or `shift`); refused in combat | refused |
| `version` | the library's version line | answers |

Under the `perf` hold alone, a feature verb answers "Not available during a performance capture."
(slash-commands-§7). On a library-absent load the host's minimal router answers, and `enable` /
`disable` still write through the schema's `writeThrough` list.
