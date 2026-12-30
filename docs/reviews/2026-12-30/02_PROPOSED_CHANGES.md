# Proposed changes — 2026-12-30

F-001 and F-003 to F-006 were tried together in a copy of the repo: all tests passed on both clients, and perf stayed at 15 checks,
0 over, on Retail. The F-007 change passed there on Retail.

## Design

| Theme | Changes | Why this way | Not chosen |
|---|---|---|---|
| Your character is read when it changed, and only then | C-001, C-003 | The filter and the freshness both belong in `modules/Context.lua`, which already has `MayBeYou` and `Invalidate` | A frame with `RegisterUnitEvent`: the event is rare, and a second frame to stand down costs more than one comparison. Refreshing in each settings page: diagnostics would still be wrong |
| Every wait ends, every read of a foreign frame is protected | C-004, C-006 | The reader already gives up on one wait and lists the line | Dropping the pending state: most empty lines do fill in a moment later |
| Pawn gets each point once | C-005 | Taking out what the parts share is exact wherever Pawn has a name for the rest | Always sending the parts: a scale with only `SpellPower` would value them at nothing |
| Tests that can fail | C-002, C-007 | `testing-§12` | - |

## Upstream change-set

Empty.

## Change by change

### C-001 (F-001) `modules/Context.lua`, `modules/Preview.lua`

```lua
function NS.addon:OnCharacterChanged(event, unit)
    if event == "PLAYER_SPECIALIZATION_CHANGED" and not Context.MayBeYou(unit) then return end
```

`OnPreviewCharacter(event, unit)` gets the same first line, through `NS.Context.MayBeYou`. **Only for this event:**
`PLAYER_ENTERING_WORLD` and `PLAYER_EQUIPMENT_CHANGED` have other first arguments. `MayBeYou(nil)` is true, so a
call without a unit works as before. Say in `docs/data-flow.md` that another unit's change is passed over.

### C-002 (F-002) tests only

One case or one assertion per row a to l, each with a `-- red under:` note. Extend existing cases where they already have the setup:
`tests/test_item_tip.lua` (a to d), `tests/test_reader.lua` (e, k), `tests/test_settings.lua` (f to h), `tests/test_pages.lua` (i),
`tests/test_tip_compare.lua` (j), `tests/test_score.lua` or `tests/test_compat.lua` (l). No product code changes.

### C-003 (F-003) `modules/Context.lua`

```lua
function Context.Get()
    if NS.IsStoodDown() then Context.Invalidate() end      -- no event is heard meanwhile
```

Nothing hovers while the addon is down, so only the settings pages and diagnostics pay. A page asks a few times per draw, each a full
read; if that shows, mark once in the page's renderer and `OnShow` instead.

### C-004 (F-004) `modules/Reader.lua`

Count the empty reads per link and stop at ten; the line is then listed as not counted.

```lua
local EMPTY_TRIES = 10
local asked = {}
local function stillEmpty(read)
    if not read.pending then return false end
    asked[read.link] = (asked[read.link] or 0) + 1
    return asked[read.link] <= EMPTY_TRIES
end
```

`modules/ItemTip.lua` asks once and then ten times more, so the block arrives on that same hover. In the copy the vest was read on the
11th ask, with 7 Stamina. Risk: a client slower than that would keep an incomplete item until your gear changes; the text for it is
"not counted", never a wrong number.

### C-005 (F-005) `modules/Score.lua`

Replace `whole` with `shared`: the least of the row's amounts, or nil when one the client has is missing. That amount goes out under
Pawn's one name and is taken off each part. What is left goes out under its own name, **added** to what is already there:

```lua
if pawnName[key] then out[pawnName[key]] = (out[pawnName[key]] or 0) + n end
```

Results in the copy: `Ap=10 Rap=5`, `SpellPower=10 Healing=15`, `HitRating=5 SpellHitRating=4` (from 5, 5 and 9). Equal amounts go over
as before. More attack power than ranged attack power still cannot be said exactly, since Pawn has no name for the melee part alone.

### C-006 (F-006) `core/CompatTooltip.lua`

```lua
local function ownerRefills(tip)
    local owner = tip:GetOwner()
    return type(owner) == "table" and type(owner.UpdateTooltip) == "function"
end

function Compat.RefillsItself(tip)
    local ok, refills = pcall(ownerRefills, tip)
    return not ok or refills                              -- an owner that may not be read is left alone
end
```

### C-007 (F-007) `tests/test_disabled.lua`

`if f ~= M.SettingsPanel and (parent == nil or parent == M.UIParent) then`, and `M.SettingsPanel:Hide()` before step 5's baseline, so
that the case fails if the exception is lost again.

### C-008 (F-008) `settings/Schema.lua`, `core/SkinSetup.lua`

Delete `NS.ResolvePath` and `NS.SkinPanelIgnored`. Check first that no stub list in `tests/test_surface_parity.lua` names them (none does today).

## What moves with them

New cases change the count (433 today): regenerate `docs/test-cases.md` and the README badge in the same commit (`testing-§5`).

## Standards conformance (v2.153.1)

| Change | Rule | |
|---|---|---|
| C-001 | `events-frames-taint-§1` | Stays on AceEvent, no private frame |
| C-002, C-007 | `testing-§12` | Each negative names the change that turns it red |
| C-003 | `slash-commands-§7` | Reads on request; registers nothing while down |
| C-004, C-005 | `testing-§4` | Each comes with its test |
| C-006 | compat | Stays in the compat family; no new member |
| C-008 | - | No rule touched |
