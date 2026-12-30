# Compat layer — Ka0s Rating Master

Every client call this addon makes outside LibKa0s's majors goes through `NS.Compat`
(`core/Compat.lua` and `core/CompatStats.lua`, compat).

## The rules

- Globals are read bare at call time, never cached at file load.
- A value that may be a 12.0 secret is checked with `NS.Compat.IsSecret` and never compared, added, joined
  or indexed.
- A missing API answers its documented absent value and never raises.
- `core/Compat.lua` is the one file that reads a `WOW_PROJECT_*` constant; every other file asks
  `NS.Compat` (clients-§3).

## The members

| Member | Answers | Source |
|---|---|---|
| `IsForever`, `IsRetail`, `ClientKey`, `ForClient` | the client | LibKa0s-Compat-1.0, with a stub |
| `IsSecret(value)` | whether the value is a 12.0 secret | LibKa0s-Compat-1.0, else `issecretvalue` |
| `InCombatLockdown` | the combat lockdown | the client; no when the API is absent |

## The stat, item and tooltip reads (`core/CompatStats.lua`)

| Member | Answers |
|---|---|
| `Resolve(name)` | a global by dotted name, or nil |
| `Call(name, ...)` | `"ok"` and the packed returns, `"absent"`, or `"error"` and the message |
| `GlobalNames(prefixes)` | every global name with one of the prefixes; for typed commands only |
| `OnTooltipItem(fn)` | whether `fn(tooltip, data)` is now called after a tooltip is filled with an item |

A return may be secret, and none of these looks at one. What the client really answers is measured by
`/rtm probe` ([forever-probes.md](forever-probes.md), [retail-probes.md](retail-probes.md)).
