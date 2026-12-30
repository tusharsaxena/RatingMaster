# Evidence: Ka0s Rating Master, second audit of 2026-12-30

Each quote was read out of the tree at `fa1ed47` when this file was written.

## Checks

| Check | Command | Result |
|---|---|---|
| Suite, Retail | `ka0s-bounded lua tests/run.lua` | exit 0: 430 passed, 0 failed, 3 skipped, 433 in all |
| Suite, WoW Forever | `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua` | the same |
| Lint | `ka0s-bounded luacheck .` | 0 warnings, 0 errors in 100 files |
| Budgets | `ka0s-bounded lua tests/perf.lua`, both clients | exit 0, 15 budget checks, 0 over |
| Complexity | `ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` | 1938 functions, highest CCN 15, no warning; the same as the recorded run `20261230-182750` |
| Library payload | `diff -r` of the tag v1.149.0's `LibKa0s/` and `libs/LibKa0s/` | only pruned Forever data, undeclared icons and sounds |
| Test kit | `diff -r` of the tag's `testkit/` and `tests/_kit/` | the same, but for line endings |
| Line endings | the playbook's byte count over all `git ls-files`, nothing excluded | 0 files disagree with the pin |
| File lengths | `git ls-files '*.lua'` without `libs/` and `tests/_kit/` | 17389 lines, largest file 687 |
| Compat members | `function Compat.X` and `Compat.X =` over `core/Compat*.lua`, unique names | 50; `UseSpell` is the only one not in `docs/compat-layer.md` |
| Issues | `gh issue list --state all --json number,title,state,labels` | #1 and #2, both CLOSED, both `state:untriaged` |

The three skips are two vendor-sync cases and one opt-out of the diagnostics gate.

## Quotes

**RTM-011**

```text
core/RatingMaster.lua:202: function addon:OnEnable()
core/RatingMaster.lua:203:     local stepError
core/RatingMaster.lua:204:     NS.Launcher:Register()
core/RatingMaster.lua:205:     NS.SyncEnabledHold()
core/RatingMaster.lua:206:     if not NS.IsStoodDown() then
core/RatingMaster.lua:207:         NS.RegisterRuntime()
core/RatingMaster.lua:208:         stepError = runAll(NS.STAND_UP)
core/RatingMaster.lua:209:     end
core/RatingMaster.lua:210:     NS.MaybeShowSkinPicker()
libs/LibKa0s/Stepper.lua:462: function lib.WhenIdle(key, fn)
```

**RTM-012**

`grep -rnE "NS\.Debug(Once|Changed|AtEnable)?\(" core modules settings`, with `tests/` and `libs/` left out:

```text
core/Database.lua:33:    if from ~= g.schemaVersion then NS.DebugAtEnable("Migrate", "v%s -> v%s", from, g.schemaVersion) end
core/LauncherSetup.lua:62:    debug         = function(tag, message) NS.Debug(tag, "%s", message) end,
core/LauncherSetup.lua:63:    debugAtEnable = function(tag, message) NS.DebugAtEnable(tag, "%s", message) end,
core/RatingMaster.lua:49:            NS.Debug("Init", "%s: %s raised: %s", event, method, err)
core/RatingMaster.lua:64:            NS.Debug("Init", "step %d raised: %s", i, err)
core/RatingMaster.lua:97:        NS.Debug("Test", "start refused (in combat)")
core/RatingMaster.lua:101:    NS.Debug("Test", "test mode %s", NS.IsTestMode() and "on" or "off")
core/RatingMaster.lua:109:    NS.Debug("Test", "test mode ended by combat")
core/RatingMaster.lua:186:        NS.Debug("Set", "switched to profile '%s'", key)
core/RatingMaster.lua:190:        NS.Debug("Set", "copied profile '%s' into '%s'", source, db:GetCurrentProfile())
core/RatingMaster.lua:194:        NS.Debug("Set", "reset profile '%s' to defaults", db:GetCurrentProfile())
core/LifecycleSetup.lua:20:    NS.Debug("State", "refused while off: %s", off and "disabled" or "a performance capture runs")
core/LifecycleSetup.lua:74:    debug     = function(tag, message) NS.Debug(tag, "%s", message) end,
core/Bus.lua:51:    if #rejected > 0 and NS.State.debug then NS.Debug("Bus", "rejected on stand-up: %s", table.concat(rejected, ", ")) end
modules/ItemTip.lua:229:    debug = function(tag, message) NS.Debug(tag, "%s", message) end,
settings/Slash.lua:149:        debug        = function(tag, message) NS.Debug(tag, "%s", message) end,
settings/OptionsSetup.lua:56:    debug         = function(tag, fmt, ...) NS.Debug(tag, fmt, ...) end,
settings/Schema.lua:224:    debug        = function(tag, fmt, ...) NS.Debug(tag, fmt, ...) end,
```

In `modules/` that is the stepper's own sink and nothing else. The caught errors with no line, and the answer that is dropped without one:

```text
core/CompatPawn.lua:31:     local ok, got = pcall(fn, ...)
core/CompatStats.lua:36:     return answered(pcall(fn, ...))
core/CompatCompare.lua:55:     local ok, main, tip = pcall(comparedOn, manager, primary)
core/CompatCompare.lua:102:     local ok, lines = pcall(comparisonLines, manager, primary and true or false, afresh)
modules/ItemTip.lua:151:     local main = covered(tip)
modules/ItemTip.lua:152:     local answer, why = ask(link, guid)
modules/ItemTip.lua:153:     if why == "pending" and main then wait(tip, link, guid) end
```

**RTM-013**

```text
core/RatingMaster.lua:120:     local when = NS.GetSetting("visibility")
modules/ItemTip.lua:154:     local profile = NS.db.profile
modules/ItemTip.lua:167: local function mayWrite(tip) return NS.MayShow() and wanted(NS.db.profile) and TB.Writable(tip) end
modules/TipCompare.lua:86:     local profile = NS.db.profile
modules/Answer.lua:46:     local cfg = NS.db.profile.upgrade
modules/Answer.lua:90:     local cfg, late = NS.db.profile.upgrade, nil
settings/Schema.lua:239: function NS.GetSetting(path)
settings/Schema.lua:240:     local v = S.Get(path)
settings/Schema.lua:241:     if v ~= nil then return v end
settings/Schema.lua:242:     local parts = SchemaLib.SplitPath(path)
```

**RTM-014**

```text
modules/Answer.lua:41: local function listen()
modules/Answer.lua:42:     if not listening then listening = Compat.OnPawnWindowClosed(function() Answer.Drop() end) end
modules/Answer.lua:43: end
core/CompatPawn.lua:77: function Compat.OnPawnWindowClosed(fn)
core/CompatPawn.lua:78:     local window = Compat.Resolve("PawnUIFrame")
core/CompatPawn.lua:79:     if type(window) ~= "table" or type(window.HookScript) ~= "function" then return false end
core/CompatPawn.lua:80:     return (pcall(window.HookScript, window, "OnHide", fn))
```

**RTM-015**

```text
tests/test_disabled.lua:65:     NS.addon:ScheduleTimer(function() end, 5)
tests/test_disabled.lua:85:     NS.addon:ScheduleTimer(function() end, 5)
tests/test_disabled.lua:147:     for event in pairs(events) do M.__fire(event) end
tests/test_disabled.lua:292:                 assertFalse(e.enabled, "grayed while disabled: " .. e.label)
tests/test_disabled.lua:307:     assertEqual(joined(regSet()), joined(R_on))
tests/test_disabled.lua:308:     -- red under: a stand-up that answers from what it read before the disable
tests/test_disabled.lua:309:     assertFalse(NS.MayShow(), "the setting changed while disabled is the one in force")
```

Partial cover elsewhere: `tests/test_item_tip.lua:534` and `:657`, `tests/test_tip_compare.lua:135`, `tests/test_answer.lua:187`, `tests/test_probe.lua:479`.

**RTM-016**

```text
modules/Preview.lua:231:     NS.Fader(f)
modules/Preview.lua:254: local function close()
modules/Preview.lua:255:     if not frame then return end
modules/Preview.lua:256:     -- With the settings gone nobody would see it fade, and it would still be fading if they came back.
modules/Preview.lua:257:     if settingsShown() then NS.FadeHide(frame) else frame:Hide() end
modules/Preview.lua:258: end
```

**RTM-017**

```text
modules/Preview.lua:20: -- A COMPANION WINDOW (standalone-windows): a close mark alone, no place of its own to remember. It can be dragged aside by its
modules/Preview.lua:192:     local marks = NS.Widgets.HeaderButtons(bar, { owner = addonName, frame = f, point = "RIGHT", y = 0, companion = true,
modules/Preview.lua:193:         makeClose = NS.MakeCloseButton, close = endTestMode })
docs/ARCHITECTURE.md:10: own tooltips. Its one window is the live preview, which opens beside the settings and never without them.
core/LauncherSetup.lua:57:     isTestMode     = function() return NS.IsTestMode() end,
core/LauncherSetup.lua:58:     toggleTestMode = function() runVerb("test") end,
```

**RTM-018**

```text
RatingMaster.toc:8: ## OptionalDeps: Ace3, LibStub, CallbackHandler-1.0, LibSharedMedia-3.0, LibDataBroker-1.1, LibDBIcon-1.0, EllesmereUI
```

`grep -n Pawn DEPENDENCIES.md` finds nothing. The Ka0s addons Drop Watcher, Outfitter Reborn and Search Master list Pawn in their TOC.

**RTM-019**

```text
.pkgmeta:5: ignore:
.pkgmeta:6:   - .luacheckrc
.pkgmeta:7:   - .pkgmeta         # dev-only: this file configures the packager; it is not part of the package
.pkgmeta:8:   - .gitignore
.pkgmeta:9:   - .gitattributes   # dev-only: the repo's line-ending policy (line-endings)
.pkgmeta:10:   - CLAUDE.md        # contributor brief (documentation-§2): developer documentation, not for players
.pkgmeta:11:   - DEPENDENCIES.md  # contributor toolchain (documentation-§7); README.md and LICENSE ship
.pkgmeta:12:   - docs             # holds docs/audits/, docs/reviews/ and docs/revendor/ too -- all dev-only
.pkgmeta:13:   - tests
.pkgmeta:14:   - media/logos/*.png   # the editable logo source (layout-§4): committed, never loadable, never shipped
.pkgmeta:15:   - media/logos/*.jpg   # a .jpg render of the logo, for the project page; same reason
.pkgmeta:16:   - "*.bak"
```

**RTM-020**

```text
docs/smoke-tests.md:5: the client build and pass or fail (and what was seen when it failed). IDs are `<THEME>-<n>`: a new check
docs/smoke-tests.md:6: takes the next free number in its theme, and a retired number is never reused. These checks are the owner's
docs/smoke-tests.md:7: to run; an agent never marks one passed.
docs/smoke-tests.md:27: | First | TIP-6, TIP-9, TIP-12 | [The tooltip block](#the-tooltip-block) | Beside other addons, their own lines, a full bag without a hitch |
docs/smoke-tests.md:28: | Then | TIP-7, TIP-10, TIP-11, TIP-13 | [The tooltip block](#the-tooltip-block) | An item still loading, enchants, items not for you, RatingBuster |
docs/smoke-tests.md:98: **TIP-11. A use effect.** Client: both. Hover a trinket whose **Use:** raises a stat for some seconds → soft gray text after that line
docs/smoke-tests.md:105: **TIP-12. A second copy.** Client: both. With two of the same item, wear one and hover the one in your bag → it is compared, and
docs/smoke-tests.md:145: **TIP-11. Not for your class.** Client: both. Hover armor or a weapon your class can never use, such as a shield on a mage → no block. Its lines may still say what a stat gives.
docs/smoke-tests.md:150: **TIP-12. A full bag.** Client: both. Straight after a login, sweep the mouse over a full bag, then over it again → no hitch either time.
```

**RTM-021**

```text
core/CompatStats.lua:103: function Compat.UseSpell(link)
modules/UseEffect.lua:29:     local spell = Compat.UseSpell(link)
docs/ARCHITECTURE.md:143: | `compat-layer.md` | Present | `core/Compat.lua` holds more than three function members (49 with `core/CompatStats.lua`, `core/CompatPawn.lua`, `core/CompatTooltip.lua` and `core/CompatComp
```

**RTM-022**

```text
docs/ARCHITECTURE.md:170: `docs/settings-rework/<date>/`, `docs/superpowers/` and `docs/investigations/`. On 2026-12-30 the first and the third exist. The spec
```

**RTM-024**

```text
modules/ItemTip.lua:36: local WARM_AFTER, WARM_AGAIN, WARM_TIMES = 3, 2, 3       -- seconds after the start, between two tries, and how many
modules/ItemTip.lua:250:         NS.addon:ScheduleTimer(learn, WARM_AFTER)
```

**RTM-025**

```text
docs/forever-quirks.md:5: <!-- BEGIN VENDORED: forever quirks catalog v2.152.0 (source: WowAddonStandards) -->
docs/midnight-quirks.md:5: <!-- BEGIN VENDORED: quirks catalog v2.152.0 (source: WowAddonStandards) -->
```

**The disabled state**

```text
core/RatingMaster.lua:144: function NS.StandDown()
core/RatingMaster.lua:145:     setTestMode(false)
core/RatingMaster.lua:146:     local first = runAll(NS.STAND_DOWN)
core/RatingMaster.lua:147:     NS.HideSkinPicker()
core/RatingMaster.lua:148:     addon:UnregisterAllEvents()
core/RatingMaster.lua:149:     addon:CancelAllTimers()
core/RatingMaster.lua:150:     NS.BusStandDown()
core/RatingMaster.lua:151:     if first ~= nil then error(first, 0) end
core/RatingMaster.lua:152: end
modules/ItemTip.lua:259: NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
modules/ItemTip.lua:260:     drop()
modules/ItemTip.lua:261:     waiting, filled, answered = setmetatable({}, weak), setmetatable({}, weak), setmetatable({}, weak)
modules/ItemTip.lua:262:     if learning then learning:Cancel() end
modules/ItemTip.lua:263:     if not hooked then return end
modules/ItemTip.lua:264:     TB.UnhookType("Item", onItem)
modules/ItemTip.lua:265:     hooked = false
modules/ItemTip.lua:266:     block:ReleaseAll()
modules/ItemTip.lua:267: end
modules/ItemTip.lua:268: 
```
