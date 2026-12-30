local _, NS = ...
-- modules/Probe.lua — `/rtm probe`: what this client answers for the functions, items and tooltips the
-- numbers will come from. The owner runs it once on each client (docs/forever-probes.md,
-- docs/retail-probes.md) and the record is read out of the saved file.
--
--   /rtm probe         records everything once, out of combat (modules/ProbeSections.lua reads it)
--   /rtm probe combat  waits for the next fight and records which answers are secret in it
--   /rtm probe shift   records whether an open item tooltip is filled again when Shift goes down
--
-- WHERE IT LIVES. RatingMasterDB.global.probe = { main = {...}, combat = {...}, shift = {...} }, each a
-- short list, newest last (debug-logging-§15: never a SavedVariables global of its own). A profile
-- reset does not touch it.
--
-- NOTHING SECRET IS STORED. Every value goes through P.Clean, which writes the word "secret" in place
-- of one; the combat check keeps no value at all, only what kind each answer was.

NS.Probe = {}
local P = NS.Probe
local L = NS.L
local Compat = NS.Compat

local KEEP = 5             -- records kept per list
local COMBAT_DELAY = 2     -- seconds into a fight before the second read
local SHIFT_WINDOW = 1     -- seconds counted on each side of the key press
local FILLS_KEPT = 50      -- tooltip fills remembered while waiting for a key press
P.SHIFT_PRESSES = 2        -- a bag item, then a worn one

-- ── Turning an answer into something that can be saved ─────────────────────────────────────────

local clean

-- A NaN or an infinity would make the whole saved file unreadable, so they are written as words.
local function cleanNumber(v)
    if v ~= v then return "nan" end
    if v == math.huge or v == -math.huge then return "inf" end
    return v
end

local function isPlainNumber(v) return not Compat.IsSecret(v) and type(v) == "number" end

-- A color table as "rrggbb", or nil when `t` is not one.
local function colorOf(t)
    local r, g, b = t.r, t.g, t.b
    if not (isPlainNumber(r) and isPlainNumber(g) and isPlainNumber(b)) then return nil end
    return ("%02x%02x%02x"):format(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5)
end

local function cleanTable(t, depth)
    local color = colorOf(t)
    if color then return color end
    local out = {}
    for k, v in pairs(t) do
        if Compat.IsSecret(k) then
            out.secretKey = true
        elseif type(k) == "string" or type(k) == "number" then
            if Compat.IsSecret(v) or type(v) ~= "function" then out[k] = clean(v, depth - 1) end
        end
    end
    return out
end

--- `v` as saved: a secret as the word "secret", nil as "nil", a color as "rrggbb", anything that
--- cannot be saved as its type in brackets.
--- @param depth number|nil how many tables deep to go (default 5)
function P.Clean(v, depth)
    depth = depth or 5
    if Compat.IsSecret(v) then return "secret" end
    local kind = type(v)
    if kind == "number" then return cleanNumber(v) end
    if kind == "string" or kind == "boolean" then return v end
    if kind == "nil" then return "nil" end
    if kind ~= "table" then return "<" .. kind .. ">" end
    if depth <= 0 then return "<table>" end
    local ok, out = pcall(cleanTable, v, depth)
    return ok and out or "<unreadable>"
end
clean = P.Clean

--- What a client function answers, as saved: "absent", "nothing", { error = message }, the one
--- return, or the list of them.
function P.Answer(name, ...)
    local status, returns = Compat.Call(name, ...)
    if status == "absent" then return "absent" end
    if status == "error" then return { error = clean(returns[1]) } end
    if returns.n == 0 then return "nothing" end
    if returns.n == 1 then return clean(returns[1]) end
    local out = {}
    for i = 1, returns.n do out[i] = clean(returns[i]) end
    return out
end

-- "secret", "nil", or "plain"; a table is "has secrets" when anything in it is secret.
local function kindOf(v, depth)
    if Compat.IsSecret(v) then return "secret" end
    if v == nil then return "nil" end
    if type(v) ~= "table" or depth <= 0 then return "plain" end
    local ok, found = pcall(function()
        for k, x in pairs(v) do
            if Compat.IsSecret(k) then return true end
            local kind = kindOf(x, depth - 1)
            if kind ~= "plain" and kind ~= "nil" then return true end
        end
        return false
    end)
    if not ok then return "unreadable" end
    return found and "has secrets" or "plain"
end

--- What kind a value is, with nothing of it kept.
function P.KindOf(v) return kindOf(v, 4) end

--- The same call with no value kept: "absent", "error", "nothing", or the kinds of its returns.
function P.Kind(name, ...)
    local status, returns = Compat.Call(name, ...)
    if status ~= "ok" then return status end
    if returns.n == 0 then return "nothing" end
    local kinds = {}
    for i = 1, returns.n do kinds[i] = kindOf(returns[i], 4) end
    return table.concat(kinds, ", ")
end

--- The one plain return of a call, for a value the probe itself needs; nil for anything else.
function P.Plain(name, index, ...)
    local status, returns = Compat.Call(name, ...)
    if status ~= "ok" or Compat.IsSecret(returns[index]) then return nil end
    return returns[index]
end

-- ── The store ──────────────────────────────────────────────────────────────────────────────────

--- Append `record` to one of the lists, dropping the oldest past KEEP.
local function store(list, record)
    local g = NS.db.global
    g.probe = g.probe or {}
    g.probe[list] = g.probe[list] or {}
    local rows = g.probe[list]
    rows[#rows + 1] = record
    while #rows > KEEP do table.remove(rows, 1) end
end

local function header()
    return {
        at = P.Plain("date", 1, "%Y-%m-%d %H:%M:%S"),
        addon = NS.Version(),
        client = Compat.ClientKey() or "unknown",
        build = P.Answer("GetBuildInfo"),
        locale = P.Answer("GetLocale"),
    }
end

-- ── /rtm probe ─────────────────────────────────────────────────────────────────────────────────

--- Read every section. One that raises is saved as its error, and the rest still run.
--- @return table record
function P.Run()
    local record = header()
    for _, section in ipairs(P.SECTIONS) do
        local ok, answer = pcall(section[2])
        if ok then record[section[1]] = answer else record[section[1]] = { error = clean(answer) } end
    end
    return record
end

local function runMain()
    local record = P.Run()
    store("main", record)
    NS.Print(L["Probe saved. Type /reload to write it to disk."])
    if record.compare.note then
        NS.Print(L["No spare gear was found in your bags, so one part is missing. Put a wearable item in a bag and run it again."])
    end
    NS.DebugLog:Report("Probe", "probe", function(out)
        for _, line in ipairs(P.Summary(record)) do out(line) end
    end)
end

-- ── /rtm probe combat ──────────────────────────────────────────────────────────────────────────

local combatArmed = false

local function finishCombat(record)
    if not combatArmed then return end
    if not Compat.InCombatLockdown() then
        NS.Print(L["That fight ended too soon. Fight again for at least five seconds."])
        return
    end
    record.during = P.CombatKinds()
    store("combat", record)
    combatArmed = false
    NS.Print(L["Combat check saved. After the fight, type /reload to write it to disk."])
end

--- A fight started. Reads once now and once COMBAT_DELAY seconds in, because the client may only
--- start hiding values after this event.
function NS.addon:OnProbeCombat()
    if not combatArmed then return end
    local record = header()
    record.start = P.CombatKinds()
    NS.addon:ScheduleTimer(function() finishCombat(record) end, COMBAT_DELAY)
end
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_DISABLED", "OnProbeCombat" }

local function armCombat()
    combatArmed = true
    NS.Print(L["Combat check ready. Hit any enemy and keep fighting for five seconds."])
end

-- ── /rtm probe shift ───────────────────────────────────────────────────────────────────────────

local keys = {}            -- this module's own event target, so letting go touches no other module's
LibStub("AceEvent-3.0"):Embed(keys)
local shift                -- the record being filled, or nil
local watching             -- whether the tooltip callback is in place: nil until asked, then a boolean
local pressPending = false
local fills = { main = {}, worn = {} }   -- when each tooltip was last filled with an item
local hovered              -- the item the main tooltip was last filled with, as saved

local function itemOf(data)
    return { guid = clean(data.guid), link = clean(data.hyperlink), id = clean(data.id) }
end

-- The item tooltip callback. It writes nothing to the tooltip, and does nothing unless armed.
local function onFill(tooltip, data)
    if not shift then return end
    local list
    if tooltip == Compat.Resolve("GameTooltip") then
        list = fills.main
        local ok, item = pcall(itemOf, data)
        hovered = ok and item or { guid = "unreadable" }
    elseif tooltip == Compat.Resolve("ShoppingTooltip1") then list = fills.worn end
    if not list then return end
    if not pressPending and #list >= FILLS_KEPT then table.remove(list, 1) end
    list[#list + 1] = GetTime()
end

local function countBetween(list, from, to)
    local n = 0
    for _, at in ipairs(list) do if at >= from and at <= to then n = n + 1 end end
    return n
end

-- A widget method's answer as saved, or "absent".
local function ask(frame, method, ...)
    if type(frame) ~= "table" or type(frame[method]) ~= "function" then return "absent" end
    local ok, v = pcall(frame[method], frame, ...)
    if not ok then return { error = clean(v) } end
    return clean(v)
end

-- The text of a worn-item tooltip as drawn, so the game's comparison lines can be told apart.
local function drawnLines(name)
    local frame = Compat.Resolve(name)
    local out = { shown = ask(frame, "IsShown"), lines = {} }
    local n = ask(frame, "NumLines")
    if out.shown ~= true or type(n) ~= "number" then return out end
    for i = 1, n do out.lines[i] = ask(Compat.Resolve(name .. "TextLeft" .. i), "GetText") end
    return out
end

-- The name of the button the open tooltip belongs to.
local function ownerName(tip)
    if type(tip) ~= "table" or type(tip.GetOwner) ~= "function" then return "absent" end
    local ok, owner = pcall(tip.GetOwner, tip)
    if not ok or Compat.IsSecret(owner) then return "unknown" end
    return ask(owner, "GetName")
end

local function openOnItem()
    local tip = Compat.Resolve("GameTooltip")
    if ask(tip, "IsShown") ~= true or #fills.main == 0 then return false end
    local kinds = Compat.Resolve("Enum.TooltipDataType")
    return ask(tip, "IsTooltipType", type(kinds) == "table" and kinds.Item or 0) ~= false
end

-- Whether this press is on the kind of item the check wants next: the first on one that is not worn, the
-- second on one that is. An item the client will not name is taken as it comes.
local function wantedItem(onWorn)
    if onWorn == "unknown" or onWorn == (#shift.presses > 0) then return true end
    if onWorn then
        NS.Print(L["You are wearing that item. Rest the mouse on an item in your bags and hold Shift again."])
    else
        NS.Print(L["You are not wearing that item. Rest the mouse on one you are wearing and hold Shift again."])
    end
    return false
end

--- Drop whatever is armed. Also the stand-down's step.
function P.Disarm()
    combatArmed, shift, pressPending = false, nil, false
    keys:UnregisterAllEvents()
end

local function finishPress(session, press, before, wornBefore)
    if shift ~= session then return end
    pressPending = false
    local list = fills.main
    press.fillsAfter = #list - before
    press.firstFillAfter = list[before + 1] and list[before + 1] - press.pressedAt or "none"
    press.wornFillsAfter = #fills.worn - wornBefore
    press.stillOpen = ask(Compat.Resolve("GameTooltip"), "IsShown")
    press.stillHeld = P.Answer("IsShiftKeyDown")
    press.worn = { drawnLines("ShoppingTooltip1"), drawnLines("ShoppingTooltip2") }
    local presses = shift.presses
    presses[#presses + 1] = press
    if #presses < P.SHIFT_PRESSES then
        NS.Print(L["Recorded %d of %d. Now do the same on an item you are wearing."]:format(#presses, P.SHIFT_PRESSES))
        return
    end
    store("shift", shift)
    shift = nil
    keys:UnregisterAllEvents()
    NS.Print(L["Shift check saved. Type /reload to write it to disk."])
end

function keys:MODIFIER_STATE_CHANGED(_, key, down)
    if not shift or pressPending or down ~= 1 then return end
    if key ~= "LSHIFT" and key ~= "RSHIFT" then return end
    if not openOnItem() then return end
    local onWorn = P.IsWorn(hovered.guid)
    if not wantedItem(onWorn) then return end
    pressPending = true
    local now = GetTime()
    local press = {
        pressedAt = now,
        fillsBefore = countBetween(fills.main, now - SHIFT_WINDOW, now),
        owner = ownerName(Compat.Resolve("GameTooltip")),
        item = hovered,
        onWorn = onWorn,
    }
    local session, before, wornBefore = shift, #fills.main, #fills.worn
    NS.addon:ScheduleTimer(function() finishPress(session, press, before, wornBefore) end, SHIFT_WINDOW)
end

local function armShift()
    if watching == nil then watching = Compat.OnTooltipItem(onFill) end
    if not watching then
        store("shift", { at = P.Plain("date", 1, "%Y-%m-%d %H:%M:%S"), client = Compat.ClientKey() or "unknown",
            error = "no item tooltip callback" })
        NS.Print(L["This client gives no item tooltip callback. That answer is saved. Type /reload to write it to disk."])
        return
    end
    fills.main, fills.worn, pressPending = {}, {}, false
    shift = header()
    shift.alwaysCompare = P.Answer("GetCVar", "alwaysCompareItems")
    shift.presses = {}
    NS.SafeRegisterEvent(keys, "MODIFIER_STATE_CHANGED", nil, NS.rejectedEvents)
    NS.Print(L["Shift check ready. Rest the mouse on an item in your bags for two seconds, then hold Shift for two seconds."])
end

-- ── The verb ───────────────────────────────────────────────────────────────────────────────────

local ACTS = { [""] = runMain, combat = armCombat, shift = armShift }

--- `/rtm probe [combat|shift]`. Refused while the addon is off and in combat; a refusal saves nothing.
function P.Verb(rest)
    local act = ACTS[(rest or ""):lower():match("^%s*(.-)%s*$")]
    if not act then
        NS.Print(L["Usage: /rtm probe, /rtm probe combat or /rtm probe shift"])
        return
    end
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) return end
    if Compat.InCombatLockdown() then
        NS.Print(L["The probe cannot start in combat. Leave combat and try again."])
        return
    end
    act()
end

NS.STAND_DOWN[#NS.STAND_DOWN + 1] = P.Disarm
