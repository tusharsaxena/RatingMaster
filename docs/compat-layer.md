# Compat layer — Ka0s Rating Master

Every client call this addon makes outside LibKa0s's majors goes through `NS.Compat`
(`core/Compat.lua`, compat).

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

The stat functions the numbers come from get their own file, `core/CompatStats.lua`, with the in-game
probe (RM-PROBE).
