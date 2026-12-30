-- tests/test_disabled.lua — slash-commands-§7's ten steps: disabled means not running.
local T = _G.RTM_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local character = dofile("tests/character.lua")
local Tip = dofile("tests/mock_tooltip.lua")
local fakePawn = dofile("tests/fake_pawn.lua")

local function regKey(r)
    return ("%s|%s|%s|%s"):format(r.kind, tostring(r.event), tostring(r.unit), tostring(r.target))
end
local function regSet(m)
    local out = {}
    for i, r in ipairs((m or M).__registrations()) do out[i] = regKey(r) end
    table.sort(out)
    return out
end
local function joined(list) return table.concat(list, "\n  ") end

--- The addon's own top-level frames on screen: parented to UIParent (or to nothing) and shown.
--- A child's own shown flag outlives its hidden parent, so only the top of each tree is read. A frame with nothing in
--- it draws nothing: the library makes such ones to hear events and to count time.
local function shownTop(m)
    m = m or M
    local out = {}
    for _, f in ipairs(m.__shownFrames()) do
        local parent = f.GetParent and f:GetParent()
        -- The settings window is the game's: test mode opens it, and what is on it is the player's to close.
        local drawn = f.GetRegions == nil or f:GetRegions() ~= nil or f:GetNumChildren() > 0
        if f ~= m.SettingsPanel and drawn and (parent == nil or parent == m.UIParent) then out[f] = true end
    end
    return out
end
local function count(set)
    local n = 0
    for _ in pairs(set) do n = n + 1 end
    return n
end
--- Frames in `after` that `before` did not have: the shows a step caused.
local function newShows(before, after)
    local out = {}
    for f in pairs(after) do
        if not before[f] then out[#out + 1] = tostring(f.GetName and f:GetName() or f) end
    end
    return out
end
local function disable() NS.SetByPath("enabled", false) end
local function enable() NS.SetByPath("enabled", true) end

local function bringUp()
    -- The skin library's EllesmereUI retry frame waits on PLAYER_LOGIN; the client fires it once.
    local skinLib = M.LibStub("LibKa0s-Skin-1.0", true)
    local retry = skinLib and skinLib.__euiEventFrame
    if retry then retry:__fire("OnEvent", "PLAYER_LOGIN") end
    -- So does the library's idle queue on the login: the font preload is a job of its own (settings/OptionsSetup.lua).
    local idle = M.LibStub("LibKa0s-Stepper-1.0").__idleFrame
    if idle then idle:__fire("OnEvent", "PLAYER_ENTERING_WORLD") end
    enable()
    NS.db.profile.skin.pickerSeen = true
    NS.addon:OnEnable()
    -- Timers an earlier suite left queued (a library window's deferred paint) are not this addon's.
    for i = #M.__timers, 1, -1 do M.__timers[i] = nil end
    return regSet()
end

-- ── A fresh addon with all it hooks ───────────────────────────────────────────────────────────
-- The shared addon has no item tooltips, no comparison manager and no Pawn, so it hooks nothing and starts no timer of
-- its own. This one has them all.

local WORN = { "Old Vest", "+7 Agility" }                  -- a worn item's tooltip, then what the game writes under it
local HEADER, CHANGE = "If you replace this item:", "-7 Agility"
local WORDS, PICKER = "RatingMaster:words", "RatingMaster:skinPicker"

local function installGame(m, g)
    local INT = "ITEM_MOD_INTELLECT_SHORT"
    g.stock = { new = { [INT] = 13 }, old = { [INT] = 10 }, other = { [INT] = 4 } }
    g.tips = Tip.install(m)
    local add = m.TooltipDataProcessor.AddTooltipPostCall
    m.TooltipDataProcessor.AddTooltipPostCall = function(kind, fn)
        g.callbacks = g.callbacks + 1
        add(kind, function(...) g.reached = g.reached + 1 fn(...) end)
    end
    m.C_Item.GetItemInfo = function(link)
        if not g.stock[link] or g.loading then return nil end
        return link, link, 3, 60, 60, "", "", 1, "INVTYPE_CHEST", 1, 1, 4, 1, 1, 0, nil
    end
    m.C_Item.GetItemStats = function(link) return g.stock[link] end
    m.ITEM_QUALITY_COLORS = { [3] = { r = 0, g = 0, b = 1 } }
    m.ITEM_DELTA_DESCRIPTION = HEADER
    g.manager = { SetItemTooltip = function() return true end, comparisonIndex = 1, comparisonItem = { hyperlink = "new" },
        compareInfo = { method = 0, item = { guid = "worn" }, additionalItems = {} } }
    m.TooltipComparisonManager = g.manager
    m.C_TooltipComparison = { GetItemComparisonDelta = function() g.asked = g.asked + 1 return { CHANGE } end }
    fakePawn(m, g.pawn)
end

--- { ns, m, tips, tip, who, S (the library's idle queue), ... }: enabled, with "old" worn. The idle moment has not come.
local function game()
    local g = { callbacks = 0, reached = 0, asked = 0, pawn = { values = {}, scales = {} } }
    g.who = { class = "MAGE", links = { [5] = "old" }, change = function(m) installGame(m, g) end }
    if not T.forever then g.who.spec, g.who.primary = 63, 4 end
    g.ns, g.m = character(T.forever and "forever" or "retail", g.who)
    g.tip, g.S = g.tips.tooltip("GameTooltip"), g.m.LibStub("LibKa0s-Stepper-1.0")
    g.tip.shoppingTooltips = { g.tips.tooltip("ShoppingTooltip1"), g.tips.tooltip("ShoppingTooltip2") }
    g.manager.tooltip = g.tip
    function g.off() g.ns.SetByPath("enabled", false) end
    function g.on() g.ns.SetByPath("enabled", true) end
    --- The tooltip's text after a hover over `link`.
    function g.hover(link)
        g.tips.show(g.tip, link or "new")
        return joined(g.tips.texts(g.tip))
    end
    --- The game compares: a worn item's tooltip after the manager's post-hooks, and how many of those ran.
    function g.compare()
        local worn = g.tip.shoppingTooltips[1]
        worn:ClearLines()
        for _, line in ipairs({ WORN[1], WORN[2], " ", HEADER, CHANGE }) do worn:AddLine(line) end
        local ran = g.m.__fireHooks({ target = g.manager, name = "SetItemTooltip" }, g.manager, true)
        return joined(g.tips.texts(worn)), ran
    end
    return g
end

local function drawn(text) return text:find("Rating Master", 1, true) ~= nil end

--- Writes, lines and frames since `quiet(m)` was asked: the function it answers fails on any.
local function quiet(m)
    m.__resetSvWrites()
    m.__resetPrinted()
    local shown = shownTop(m)
    return function(what)
        assertEqual(#m.__svWrites(), 0, "SavedVariables writes from " .. what)
        assertEqual(joined(m.__printed()), "", "lines printed by " .. what)
        assertEqual(joined(newShows(shown, shownTop(m))), "", "frames shown by " .. what)
    end
end

-- Every timer the addon starts with the library there, each with what starts it and its delay. `arm` leaves it armed.
local TIMERS = {
    { "the stepper that learns the client's words", 0, function(g) g.S.RunIdle(WORDS) end },
    { "the words the client had not fetched", 2, function(g)
        g.ns.LineText.Step = function() return true end
        g.S.RunIdle(WORDS)
        g.m.__fireTimers()
    end },
    { "the learning after a later start", 3, function(g)
        g.off()
        g.S.RunIdle(WORDS)
        g.on()
    end },
    { "an item still loading", 0.3, function(g)
        g.loading = true
        g.hover()
    end },
    { "the probe's second read of a fight", 2, function(g)
        g.ns.Slash:OnSlash("probe combat")
        g.m.__fire("PLAYER_REGEN_DISABLED")
    end },
    { "the probe's wait after a key press", 1, function(g)
        g.ns.SetByPath("summary.detail", "ctrl")           -- or the press fills the tooltip again, which arms the library's
        g.ns.Slash:OnSlash("probe shift")
        g.hover()
        g.m.__fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
    end },
}

local function delays(m)
    local out = {}
    for i, t in ipairs(m.__timers()) do out[i] = tostring(t.delay) end
    return table.concat(out, ",")
end

test("disabled 1: the enabled addon has registrations, one-way hooks and timers to stand down from", function()
    assertTrue(#bringUp() > 0, "the baseline registration set is empty")
    local g = game()
    assertTrue(#regSet(g.m) > 0, "so is the fresh addon's")
    assertTrue(g.callbacks >= 1, "no item callback was put on")
    -- The other baseline: the armed timers, all the addon's own. There is no frame baseline: the addon's one frame,
    -- the live preview, shows in test mode alone (step 5).
    -- red under: a learnLater in modules/ItemTip.lua that asks for nothing
    assertEqual(g.S.IdleState(WORDS), "queued")
    g.S.RunIdle(WORDS)
    assertEqual(delays(g.m), "0", "the stepper's next frame")
end)

test("disabled 2-3: writing `enabled` through the seam leaves NOTHING registered", function()
    -- red under: drop addon:UnregisterAllEvents() (or NS.BusStandDown()) from NS.StandDown
    -- (core/RatingMaster.lua): the addon's events or a module's bus target survive the disable.
    bringUp()
    local target = NS.NewBusTarget()
    target:RegisterMessage(NS.MSG.TEST_MODE_CHANGED, function() end)
    disable()
    assertEqual(#regSet(), 0, "survivors:\n  " .. joined(regSet()))
    enable()
    target:UnregisterAllMessages()
end)

test("disabled 4: none of the addon's timers is left armed", function()
    for _, row in ipairs(TIMERS) do
        local g = game()
        local name, delay, arm = row[1], row[2], row[3]
        assertEqual(delays(g.m), "", "precondition: nothing is armed before " .. name)
        arm(g)
        assertEqual(delays(g.m), tostring(delay), "precondition: armed by " .. name)
        g.off()
        -- red under: drop addon:CancelAllTimers() from NS.StandDown (core/RatingMaster.lua), and for the stepper
        -- learning:Cancel() from the stand-down of modules/ItemTip.lua
        assertEqual(delays(g.m), "", "left armed: " .. name)
    end
end)

test("disabled 4a: the idle moment coming while it is off learns nothing, offers nothing and arms nothing", function()
    local g = game()
    local steps = 0
    g.ns.LineText.Step = function() steps = steps + 1 return false end
    g.ns.db.profile.skin.pickerSeen = false
    g.ns.OfferSkinPicker()
    assertEqual(g.S.IdleState(WORDS) .. " " .. g.S.IdleState(PICKER), "queued queued")
    g.off()
    local check = quiet(g.m)
    g.m.__fire("PLAYER_ENTERING_WORLD")
    for _ = 1, 9 do g.m.__fireTimers() end
    assertEqual(g.S.IdleState(WORDS) .. " " .. g.S.IdleState(PICKER), "done done", "both jobs were reached")
    -- red under: a learn that does not ask NS.IsStoodDown() with a stepper made without `lifecycle` (modules/ItemTip.lua;
    -- either one alone is enough to keep it still)
    assertEqual(steps, 0, "the client's words were learned")
    assertEqual(delays(g.m), "", "a timer was armed")
    -- red under: a NS.MaybeShowSkinPicker that does not ask NS.IsStoodDown() (core/SkinSetup.lua)
    check("an idle job")
end)

test("disabled 4b: a raising stand-down step still leaves nothing registered or armed", function()
    bringUp()
    NS.addon:ScheduleTimer(function() end, 5)
    local planted = function() error("planted stand-down failure", 0) end
    table.insert(NS.STAND_DOWN, 1, planted)
    local ok, err = pcall(disable)
    for i = #NS.STAND_DOWN, 1, -1 do
        if NS.STAND_DOWN[i] == planted then table.remove(NS.STAND_DOWN, i) end
    end
    -- red under: the bare runAll in core/RatingMaster.lua, which lets the first raising step abort
    -- NS.StandDown before the events, timers and bus are torn down
    assertFalse(ok, "the planted step's error did not reach the caller")
    assertTrue(tostring(err):find("planted stand-down failure", 1, true) ~= nil, "wrong error: " .. tostring(err))
    assertEqual(#regSet(), 0, "survivors:\n  " .. joined(regSet()))
    assertEqual(#M.__timers(), 0, "timers left armed after a raising step")
    enable()
end)

test("disabled 5: what was running is taken down: test mode, the skin picker, the tooltip text's yes", function()
    bringUp()
    -- red under: a shownTop that counts the settings window, which test mode opens
    if M.SettingsPanel then M.SettingsPanel:Hide() end
    local before = shownTop()
    NS.ToggleTestMode()
    NS.RunSkinVerb()
    assertTrue(NS.IsTestMode() and NS.MayShow(), "precondition: test mode is on and tooltips may be written")
    assertTrue(count(shownTop()) > count(before), "precondition: the picker is on screen")
    assertTrue(NS.Preview.Frame():IsShown(), "precondition: so is the live preview")
    disable()
    -- red under: an NS.StandDown that leaves the flag, or skips NS.HideSkinPicker
    assertFalse(NS.IsTestMode(), "test mode survived the stand-down")
    assertFalse(NS.Preview.Frame():IsShown(), "the live preview survived it")
    assertFalse(NS.MayShow(), "tooltips may still be written while disabled")
    assertEqual(joined(newShows(before, shownTop())), "", "a frame survived the stand-down")
    NS.ToggleTestMode()
    assertFalse(NS.IsTestMode(), "test mode came back while disabled")
    enable()
end)

test("disabled 5b: what the block hung on an open tooltip goes with the disable", function()
    local g = game()
    g.hover()
    local function showing()
        local n = 0
        for _, r in ipairs(g.tips.hung(g.tip)) do if r.alpha ~= 0 then n = n + 1 end end
        return n
    end
    assertTrue(showing() > 0, "precondition: something hangs there")
    g.off()
    -- red under: drop block:ReleaseAll() from the stand-down of modules/ItemTip.lua
    assertEqual(showing(), 0, "left on the open tooltip")
end)

test("disabled 6: firing every baseline event writes nothing, says nothing, shows nothing", function()
    bringUp()
    -- event -> every target registered for it: the addon object, and any module's own tracked
    -- bus target.
    local events = {}
    for _, r in ipairs(M.__registrations()) do
        if r.kind ~= "message" then
            events[r.event] = events[r.event] or {}
            events[r.event][r.target] = true
        end
    end
    assertTrue(events.PLAYER_REGEN_DISABLED, "the combat-entry event is in the baseline by name")
    -- red under: a handler that prints, writes or shows before it asks anything, as a NS.Print at the top of
    -- addon:OnEnterCombat (core/RatingMaster.lua)
    disable()
    M.__resetSvWrites()
    M.__resetPrinted()
    local shown = shownTop()
    for event in pairs(events) do M.__fire(event) end
    assertEqual(#M.__svWrites(), 0, "SavedVariables writes from a game event")
    assertEqual(#M.__printed(), 0, "lines printed: " .. joined(M.__printed()))
    assertEqual(joined(newShows(shown, shownTop())), "", "frames shown by a game event")
    -- Each fire must be shown to reach a handler, or the silence above is the harness's.
    for event, targets in pairs(events) do
        local reached = 0
        for target in pairs(targets) do reached = reached + M.__fireUnconditional(target, event) end
        assertTrue(reached >= 1, event .. " reached no handler, so step 6 proved nothing")
    end
    assertEqual(#M.__printed(), 0, "lines printed by a handler fired after the stand-down")
    assertEqual(#M.__svWrites(), 0, "SavedVariables writes by a handler fired after the stand-down")
    assertEqual(joined(newShows(shown, shownTop())), "", "frames shown by a handler fired after the stand-down")
    enable()
end)

test("disabled 6b: the hooks that cannot be taken off write nothing, say nothing and show nothing", function()
    local g = game()
    local ns, m = g.ns, g.m
    local drops, drop = 0, ns.Answer.Drop
    ns.Answer.Drop = function() drops = drops + 1 drop() end
    ns.Slash:OnSlash("probe shift")                        -- puts the probe's item callback on, and arms it
    -- Up, each does its work, so the silence below is the addon's and not the harness's.
    assertTrue(drawn(g.hover()), "precondition: a hover draws the block")
    local compared, ran = g.compare()
    assertEqual(ran, 1, "precondition: the comparison manager is hooked")
    assertFalse(compared:find(CHANGE, 1, true) ~= nil, "precondition: the game's change is taken off")
    assertEqual(type(g.pawn.close), "function", "precondition: Pawn's window is hooked")
    drops = 0
    g.pawn.close()
    assertEqual(drops, 1, "precondition: closing Pawn's window lets go of the answers")

    g.off()
    local check = quiet(m)
    -- The item callbacks, the block's and the probe's. The second is seen by what it reads of the item.
    g.reached, drops = 0, 0
    local reads = 0
    local data = setmetatable({}, { __index = function() reads = reads + 1 end })
    g.tips.show(g.tip, "new", data)
    assertEqual(g.callbacks, 2, "the block's callback and the probe's")
    assertEqual(g.reached, g.callbacks, "each was called")
    -- red under: an onItem without mayWrite, with TB.UnhookType gone from the stand-down (modules/ItemTip.lua); and
    -- drop P.Disarm from NS.STAND_DOWN (modules/Probe.lua)
    assertEqual(reads, 0, "the item was read")
    assertEqual(joined(g.tips.texts(g.tip)), "Item", "only the game's own line")
    m.__fireTimers()                                       -- the library takes down what hung there in the next frame
    for _, r in ipairs(g.tips.hung(g.tip)) do
        assertEqual(r.alpha, 0, "still on the tooltip: " .. r.kind .. " " .. tostring(r.text))
    end
    -- The client has filled a tooltip.
    for _, name in ipairs({ "GameTooltip", "ItemRefTooltip" }) do
        local tip, counted = g.tips.tooltip(name), 0
        local numLines = tip.NumLines
        tip.NumLines = function(...) counted = counted + 1 return numLines(...) end
        assertEqual(m.__fireHooks({ target = tip, name = "ProcessInfo" }, tip, {}), 1, name .. " is hooked")
        tip.NumLines = numLines
        -- red under: an onFilled that does not ask `hooked` (modules/ItemTip.lua)
        assertEqual(counted, 0, name .. "'s lines were counted")
    end
    -- The game has compared.
    g.asked = 0
    compared, ran = g.compare()
    assertEqual(ran, 1, "the manager's hook was reached")
    -- red under: a mayHide that does not ask NS.MayShow() (modules/TipCompare.lua)
    assertEqual(compared, joined({ WORN[1], WORN[2], " ", HEADER, CHANGE }), "the game's lines are left alone")
    assertEqual(g.asked, 0, "and the client is asked nothing")
    -- Pawn's window has closed.
    g.pawn.close()
    -- red under: a Pawn hook that does not ask NS.IsStoodDown() (modules/Answer.lua)
    assertEqual(drops, 0, "the answers were let go of again")
    assertEqual(delays(m), "", "a hook armed a timer")
    -- red under: a print, a write or a frame in any of them ahead of its question
    check("a one-way hook")
end)

test("disabled 7: every live verb answers, and each feature verb refuses on one line", function()
    local LIVE = {
        help = true, config = true, version = true, enable = true, disable = true, debug = true,
        perf = true, get = true, set = true, list = true, reset = true, resetall = true,
        diagnostics = true,
    }
    local realOpen, opened = NS.OpenOptionsPanel, 0
    NS.OpenOptionsPanel = function() opened = opened + 1 end
    bringUp()
    local refusal = NS.Slash:DisabledLine()
    for _, entry in ipairs(NS.COMMANDS) do
        local verb = entry[1]
        disable()
        M.__resetPrinted()
        NS.Slash:OnSlash(verb)
        local out = M.__printed()
        if verb == "help" then
            -- help prints the whole index while disabled (the library heads it with the notice).
            assertTrue(#out > 2, "/rtm help prints the index while disabled: " .. joined(out))
        elseif LIVE[verb] then
            for _, line in ipairs(out) do
                assertFalse(line:find(refusal, 1, true) ~= nil, "/rtm " .. verb .. " refused: " .. line)
            end
        else
            -- red under: no isEnabled in the descriptor (settings/Slash.lua)
            assertEqual(#out, 1, "/rtm " .. verb .. " refuses on ONE line: " .. joined(out))
            assertTrue(out[1]:find(refusal, 1, true) ~= nil, "/rtm " .. verb .. ": " .. tostring(out[1]))
        end
    end
    -- The reserved verbs' other forms: `debug diagnostics` answers as `diagnostics` does.
    for _, line in ipairs({ "debug diagnostics", "diagnostics" }) do
        disable()
        M.__resetPrinted()
        NS.Slash:OnSlash(line)
        local out = M.__printed()
        assertTrue(#out >= 1, "/rtm " .. line .. " printed nothing while disabled")
        for _, l in ipairs(out) do
            assertFalse(l:find(refusal, 1, true) ~= nil, "/rtm " .. line .. " refused: " .. l)
        end
    end
    NS.DebugLog:Hide()
    disable()
    opened = 0
    NS.Slash:OnSlash("")
    assertEqual(opened, 1, "a bare /rtm opens the settings panel while disabled")
    NS.OpenOptionsPanel = realOpen
    enable()
    -- Under the perf hold alone, a feature verb answers the capture line, never the disabled one.
    NS.Lifecycle:Hold(NS.HOLD_PERF)
    M.__resetPrinted()
    NS.Slash:OnSlash("test")
    NS.Lifecycle:Release(NS.HOLD_PERF)
    local out = M.__printed()
    assertEqual(#out, 1, joined(out))
    assertTrue(out[1]:find("Not available during a performance capture.", 1, true) ~= nil, out[1])
    assertFalse(out[1]:find(refusal, 1, true) ~= nil, "the perf hold answered the disabled line")
end)

-- Slash 24's isPerfHeld: under the perf hold alone, the dispatcher refuses every feature verb on the
-- capture line before its handler runs.
test("disabled 7b: under the perf hold alone every feature verb refuses on the capture line and writes nothing", function()
    local LIVE = {
        help = true, config = true, version = true, enable = true, disable = true, debug = true,
        perf = true, get = true, set = true, list = true, reset = true, resetall = true,
        diagnostics = true,
    }
    bringUp()
    enable()
    local line = NS.Slash:PerfHeldLine()
    T.assertLibraryConstant(line, "LibKa0s-Slash-1.0", "PERF_HELD_LINE")
    for _, entry in ipairs(NS.COMMANDS) do
        local verb = entry[1]
        if not LIVE[verb] then
            NS.Lifecycle:Hold(NS.HOLD_PERF)
            M.__resetSvWrites()
            M.__resetPrinted()
            NS.Slash:OnSlash(verb)
            local out, writes = M.__printed(), #M.__svWrites()
            NS.Lifecycle:Release(NS.HOLD_PERF)
            -- red under: no isPerfHeld in the descriptor (/rtm test answers its own line under the hold)
            assertEqual(#out, 1, "/rtm " .. verb .. " refuses on ONE line: " .. joined(out))
            assertTrue(out[1]:find(line, 1, true) ~= nil, "/rtm " .. verb .. ": " .. tostring(out[1]))
            assertEqual(writes, 0, "/rtm " .. verb .. " wrote SavedVariables under the perf hold")
        end
    end
end)

--- A headless MenuUtil: CreateContextMenu runs the generator on a recording root and answers it.
local function menuMock()
    local root = { rows = {} }
    local function entry(kind, label, choose)
        local e = { kind = kind, label = label, choose = choose, enabled = true }
        function e.SetEnabled(_, on) e.enabled = on and true or false end
        root.rows[#root.rows + 1] = e
        return e
    end
    function root.CreateTitle(_, label) return entry("title", label) end
    function root.CreateCheckbox(_, label, _, choose) return entry("checkbox", label, choose) end
    function root.CreateButton(_, label, choose) return entry("button", label, choose) end
    return { CreateContextMenu = function(owner, gen) gen(owner, root) end }, root
end

test("disabled 8: the launcher's clicks while disabled", function()
    -- red under: a launcher without the isEnabled accessor (core/LauncherSetup.lua), whose menu has no Enabled and grays
    -- nothing.
    bringUp()
    disable()
    local realOpen, opened = NS.OpenOptionsPanel, 0
    NS.OpenOptionsPanel = function() opened = opened + 1 end
    M.__resetSvWrites()
    local shown = shownTop()
    NS.Launcher:Object().OnClick(nil, "LeftButton")
    assertEqual(opened, 1, "left-click opens the panel while disabled")
    assertEqual(joined(newShows(shown, shownTop())), "", "the left-click showed a frame")
    -- Right: the options menu, Enabled clickable and every other entry grayed.
    local realMU = M.MenuUtil
    local mu, root = menuMock()
    M.MenuUtil = mu
    opened = 0
    NS.Launcher:Object().OnClick(nil, "RightButton")
    M.MenuUtil = realMU
    NS.OpenOptionsPanel = realOpen
    assertEqual(opened, 0, "right-click opens the menu, not the panel")
    local checks = 0
    for _, e in ipairs(root.rows) do
        if e.kind == "checkbox" then
            checks = checks + 1
            if e.label == "Enabled" then
                assertTrue(e.enabled, "Enabled is clickable while disabled: " .. e.label)
            else
                assertFalse(e.enabled, "grayed while disabled: " .. e.label)
            end
        end
    end
    assertEqual(checks, 2, "the menu lists Enabled and Test mode")
    assertEqual(#M.__svWrites(), 0, "opening the menu wrote SavedVariables")
    assertEqual(joined(newShows(shown, shownTop())), "", "opening the menu showed a frame")
    -- A client that ran a grayed entry's click all the same.
    local clicked, refusal = 0, NS.Slash:DisabledLine()
    M.__resetPrinted()
    for _, e in ipairs(root.rows) do
        if not e.enabled then
            clicked = clicked + 1
            e.choose()
            -- red under: an openSkinPicker that does not ask NS.StoodDownRefusal() (core/LauncherSetup.lua), and for Test
            -- mode a NS.ToggleTestMode that does not, with the library's own question gone
            assertFalse(NS.IsTestMode(), "test mode came on from " .. e.label)
            assertEqual(joined(newShows(shown, shownTop())), "", "a frame was shown by " .. e.label)
            assertEqual(#M.__svWrites(), 0, "SavedVariables writes from " .. e.label)
        end
    end
    assertEqual(clicked, 2, "Test mode and the skin selector are the grayed entries")
    for _, line in ipairs(M.__printed()) do
        assertTrue(line:find(refusal, 1, true) ~= nil, "a grayed entry said more than the refusal: " .. line)
    end
    enable()
end)

test("disabled 8b: under the perf hold alone the menu's skin selector opens nothing and says why", function()
    bringUp()
    local realMU = M.MenuUtil
    local mu, root = menuMock()
    NS.Lifecycle:Hold(NS.HOLD_PERF)
    M.MenuUtil = mu
    NS.Launcher:Object().OnClick(nil, "RightButton")
    M.MenuUtil = realMU
    local shown = shownTop()
    M.__resetPrinted()
    root.rows[#root.rows].choose()
    local out, new = M.__printed(), newShows(shown, shownTop())
    NS.HideSkinPicker()
    NS.Lifecycle:Release(NS.HOLD_PERF)
    -- red under: an openSkinPicker that does not ask NS.StoodDownRefusal() (core/LauncherSetup.lua)
    assertEqual(joined(new), "", "the picker opened during a capture")
    assertEqual(#out, 1, joined(out))
    assertTrue(out[1]:find(NS.Slash:PerfHeldLine(), 1, true) ~= nil, out[1])
end)

test("disabled 9: re-enabling restores the registration set from current state", function()
    local R_on = bringUp()
    disable()
    NS.SetByPath("visibility", "never")   -- one setting changed while disabled
    enable()
    assertEqual(joined(regSet()), joined(R_on))
    -- red under: drop NS.ReadLive() from the announce in settings/Schema.lua, so that the old value stays
    assertFalse(NS.MayShow(), "the setting changed while disabled is the one in force")
    NS.SetByPath("visibility", "always")
end)

test("disabled 9b: after the second start a hover draws the block again, from what holds now", function()
    local g = game()
    local before, registered = g.hover(), joined(regSet(g.m))
    assertTrue(drawn(before), before)
    assertTrue(before:find("old", 1, true) ~= nil, "precondition: compared with the worn item: " .. before)
    g.off()
    assertEqual(g.hover(), "Item", "precondition: none while it is off")
    g.who.links[5] = "other"                               -- another vest put on, which nothing heard
    g.on()
    assertEqual(joined(regSet(g.m)), registered)
    local after = g.hover()
    -- red under: a stand-up that does not call TB.HookType (modules/ItemTip.lua)
    assertTrue(drawn(after), after)
    -- red under: drop Context.Invalidate from NS.STAND_UP (modules/Context.lua)
    assertTrue(after:find("other", 1, true) ~= nil, "compared with what is worn now: " .. after)
    assertEqual(select(2, after:gsub("Rating Master", "")), 1, "once: " .. after)
    -- The hooks that stayed work again, and none was put on a second time.
    local compared, ran = g.compare()
    assertEqual(ran, 1)
    assertFalse(compared:find(CHANGE, 1, true) ~= nil, "the game's change is taken off again")
    -- red under: a stand-up that does not keep `watched` (modules/ItemTip.lua)
    assertEqual(g.m.__fireHooks({ target = g.tip, name = "ProcessInfo" }, g.tip, {}), 1)
end)

test("disabled 10: releasing ONE hold does not resurrect an addon the other holds down", function()
    -- red under: an enable path, or a perf resume, that calls NS.StandUp() directly instead of
    -- releasing its hold - the registration set comes back non-empty under the other hold.
    bringUp()
    T.assertLatchHoldOrder{
        lifecycle = NS.Lifecycle, perfHold = NS.HOLD_PERF,
        setEnabled = function(on) NS.SetByPath("enabled", on) end,
        regSet = regSet, label = "RatingMaster",
    }
end)
