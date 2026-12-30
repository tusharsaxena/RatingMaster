# Checks — 2026-12-30

Results are blank. The in-client ones are the owner's to run.

## Before you start

From the repo root, for each client:

```
~/.claude/dev-copilot/bin/ka0s-bounded luacheck .
~/.claude/dev-copilot/bin/ka0s-bounded lua5.1 tests/run.lua
KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua5.1 tests/run.lua
~/.claude/dev-copilot/bin/ka0s-bounded lua5.1 tests/perf.lua
```

Pass: 0 warnings, 0 failed, 0 over budget.

## Per change

| Change | Setup | Steps | Expected |
|---|---|---|---|
| C-001 | headless, both clients | Read the signature, fire `PLAYER_SPECIALIZATION_CHANGED` with `party2`, then with `player` | Unchanged after the first, changed after the second. The same two fires redraw the preview not at all, then once |
| C-002 | a copy of the repo | Make each change in the F-002 table | At least one test fails for each |
| C-003 | headless | Read the context as `MAGE:64`, turn the addon off, set the specialization to 63, read again | `MAGE:63` |
| C-004 | headless | Read an item with +7 Stamina and a line "Equip:" with nothing after it, 11 times | Pending ten times, then 7 Stamina and the line listed as not counted |
| C-005 | headless | `Score.ForPawn` with 10 and 15; 10 and 10; spell damage 10 and healing 25 | `Ap=10 Rap=5`; `Ap=10`; `SpellPower=10 Healing=15` |
| C-006 | headless | `Compat.RefillsItself` with an owner whose fields raise | `true`, no error |
| C-007 | a copy of the repo | Remove the added parentheses | "disabled 5" fails |
| C-008 | repo root | `git grep -n "ResolvePath\|SkinPanelIgnored" -- core modules settings tests/*.lua` | No line |

## In the game

1. **C-001, either client, in a party.** Run `/rtm test`, then have a party member change specialization. Pass: the preview stays as it is,
   and hovering an item shows the same numbers as before.
2. **C-003, Retail.** Hover an item, `/rtm disable`, change your specialization, open the Stats page. Pass: it names the new one.
   Then `/rtm enable`.
3. **C-006, either client.** Click an item link in chat, press and let go of Shift. Pass: the full detail comes and goes, no Lua error.
4. **Regression, both clients.** Hover a ring, a trinket with a "Use:" effect and a two-hander. Pass: block, item text and badge as before.
5. **General visibility (F-002 a).** Set it to Never and hover an item. Pass: no text of this addon's. Set it back to Always.

## Performance

`tests/perf.lua`: `hover_repeat` leaves no garbage and stays within its budget, as today.

## Sign-off

| Change | Tested? | Pass/Fail | Notes |
|---|---|---|---|
| C-001 | | | |
| C-002 | | | |
| C-003 | | | |
| C-004 | | | |
| C-005 | | | |
| C-006 | | | |
| C-007 | | | |
| C-008 | | | |
