-- tests/test_probe.lua — `/rtm probe` (modules/Probe.lua, modules/ProbeSections.lua) and the reads
-- under it (core/CompatStats.lua): what is saved, what is refused, and that no secret gets in.
local T = _G.RTM_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local HELM = "|cffffffff|Hitem:100:55:66::::7::60|h[Helm]|h|r"
local CHEST = "|cffffffff|Hitem:200::::::::60|h[Chest]|h|r"

local function tooltipData(name)
    return { type = 0, guid = "Item-" .. name, lines = {
        { type = 22, leftText = name, leftColor = { r = 1, g = 1, b = 1 } },
        { type = 0, leftText = "+13 Intellect", leftColor = { r = 0, g = 1, b = 0 } },
    } }
end

local function installItems(m)
    m.GetInventoryItemLink = function(_, slot) return slot == 1 and HELM or nil end
    m.C_Item = {
        GetItemStats = function(link)
            return { ITEM_MOD_INTELLECT_SHORT = link:find(":55:", 1, true) and 13 or 8 }
        end,
        GetItemInfo = function(link) return "Item", link, 2, 40 end,
        GetItemInfoInstant = function() return 200, "Armor", "Cloth", "INVTYPE_CHEST" end,
    }
    m.C_TooltipInfo = {
        GetInventoryItem = function() return tooltipData("Helm") end,
        GetBagItem = function() return tooltipData("Chest") end,
        GetHyperlink = function() return tooltipData("Bare") end,
    }
    m.C_Container = {
        GetContainerNumSlots = function(bag) return bag == 0 and 2 or 0 end,
        GetContainerItemLink = function(bag, slot) return bag == 0 and slot == 1 and m.__bagLink or nil end,
    }
    m.C_TooltipComparison = {
        GetItemComparisonInfo = function() return { method = 0, item = { guid = "worn" }, additionalItems = {} } end,
        GetItemComparisonDelta = function(_, worn) return { "+5 for " .. worn.guid } end,
    }
end

local function installTooltips(m)
    m.__fill = nil
    m.TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) m.__fill = fn end }
    m.Enum = m.Enum or {}
    m.Enum.TooltipDataType = { Item = 0 }
    m.GameTooltip = { IsShown = function() return true end, IsTooltipType = function() return m.__onItem end,
                      GetOwner = function() return { GetName = function() return "BagButton1" end } end }
    m.ShoppingTooltip1 = { IsShown = function() return true end, NumLines = function() return 1 end }
    m.ShoppingTooltip1TextLeft1 = { GetText = function() return "If you replace this item" end }
    m.__onItem = true
end

-- A client that answers everything the probe asks, less what `change` takes away.
local function client(change)
    return function(m)
        m.__bagLink, m.__combat, m.__clock = CHEST, false, 100
        m.InCombatLockdown = function() return m.__combat end
        m.GetTime = function() return m.__clock end
        m.date = function() return "2026-12-30 10:00:00" end
        m.UnitStat = function(_, stat) return 50 + stat, 60 + stat, 10, 0 end
        m.GetCombatRatingBonusForCombatRatingValue = function(_, value) return value / 8 end
        m.GetCritChanceFromStat = function(_, value) return value / 2000 end
        m.UnitHPPerStamina = function() return 10 end
        installItems(m)
        installTooltips(m)
        -- The addon reads globals by name through _G, which the loader hands it as the real one.
        m._G = setmetatable({ ITEM_MOD_PLANTED = "%c%s Planted", CR_PLANTED = 77 }, {
            __index = function(_, k)
                local v = rawget(m, k)
                if v ~= nil then return v end
                return _G[k]
            end,
            __newindex = function(_, k, v) _G[k] = v end,
        })
        if change then change(m) end
    end
end

local function boot(change)
    local ns, m = T.enableAddon{ mock = client(change) }
    m.__resetPrinted()
    return ns, m
end

local function said(m) return table.concat(m.__printed(), "\n") end
local function has(text, needle) return text:find(needle, 1, true) ~= nil end

-- Every string and number anywhere in a saved table, and whether a non-saveable value is in it.
local function walk(t, visit)
    for k, v in pairs(t) do
        visit(k)
        if type(v) == "table" and not T.isSecret(v) then walk(v, visit) else visit(v) end
    end
end

test("probe_records_all_sections: one run saves every section of the design's list", function()
    local ns, m = boot()
    ns.Slash:OnSlash("probe")
    local saved = ns.db.global.probe.main
    assertEqual(#saved, 1)
    local r = saved[1]
    for _, key in ipairs({ "character", "talents", "functions", "sheet", "items", "compare", "strings",
                           "constants", "parts", "build", "locale", "client", "at" }) do
        assertTrue(r[key] ~= nil, "missing section " .. key)
        assertTrue(type(r[key]) ~= "table" or r[key].error == nil, key .. " failed: "
            .. tostring(type(r[key]) == "table" and r[key].error))
    end
    assertEqual(r.client, T.forever and "forever" or "retail")
    -- red under: a rating or stat input dropped from the lists
    assertEqual(r.functions["GetCombatRatingBonusForCombatRatingValue(8, 16)"], 2)
    assertEqual(r.functions["GetCombatRatingBonusForCombatRatingValue(32, 28)"], 3.5)
    assertEqual(r.functions["GetCritChanceFromStat(2, 100)"], 0.05)
    assertEqual(r.functions["GetCritChanceFromStat(2, 62)"], 0.031, "the current Agility is asked too")
    assertEqual(r.sheet["UnitStat(player, 4)"][2], 64)
    local helm = r.items[1]
    assertEqual(helm.slot, 1)
    assertEqual(helm.link, HELM)
    assertEqual(helm.stats.ITEM_MOD_INTELLECT_SHORT, 13)
    assertEqual(helm.tooltip.lines[2].leftText, "+13 Intellect")
    assertEqual(helm.tooltip.lines[2].type, 0)
    assertEqual(helm.tooltip.lines[2].leftColor, "00ff00")
    assertEqual(helm.bare.stats.ITEM_MOD_INTELLECT_SHORT, 8, "read again without its enchant")
    assertTrue(has(helm.bare.link, "item:100::::::7:"), helm.bare.link)
    assertEqual(r.compare.items[1].byLink.delta[1], "+5 for worn")
    assertEqual(r.compare.items[1].byGUID.delta[1], "+5 for worn")
    assertEqual(r.strings.ITEM_MOD_PLANTED, "%c%s Planted")
    assertEqual(r.constants.CR_PLANTED, 77)
    assertTrue(has(said(m), "Probe saved. Type /reload"), said(m))
end)

test("probe: the read-out is a console report with one pointer, and leaves logging off", function()
    local ns, m = boot()
    ns.Slash:OnSlash("probe")
    local pointers = 0
    for _, line in ipairs(m.__printed()) do
        if has(line, "lines written to the debug console") then pointers = pointers + 1 end
    end
    assertEqual(pointers, 1, said(m))
    assertEqual(#m.__printed(), 2, said(m))
    assertTrue(ns.DebugLog:IsShown(), "the console is revealed")
    assertEqual(ns.State.debug, false)
    ns.DebugLog:Hide()
end)

test("probe_missing_api_is_absent: a client with none of it still saves a whole record", function()
    local ns, m = boot(function(m)
        for _, name in ipairs({ "GetCombatRatingBonusForCombatRatingValue", "GetCritChanceFromStat", "UnitStat",
                                "UnitHPPerStamina", "C_Item", "C_TooltipInfo", "C_Container", "C_TooltipComparison",
                                "GetInventoryItemLink", "TooltipDataProcessor" }) do m[name] = nil end
    end)
    ns.Slash:OnSlash("probe")
    local r = ns.db.global.probe.main[1]
    assertEqual(r.functions.GetCombatRatingBonusForCombatRatingValue, "absent")
    assertEqual(r.functions.UnitHPPerStamina, "absent")
    assertEqual(r.sheet.UnitStat, "absent")
    assertEqual(r.strings.ITEM_MOD_INTELLECT, "absent")
    for key, section in pairs(r) do
        assertTrue(type(section) ~= "table" or section.error == nil, key .. " failed")
    end
    -- red under: no word to the owner when the comparison part had nothing to read
    assertTrue(has(said(m), "No spare gear was found"), said(m))
end)

test("probe: a function that raises is saved as its error, and the rest still run", function()
    local ns = boot(function(m) m.UnitHPPerStamina = function() error("planted", 0) end end)
    ns.Slash:OnSlash("probe")
    local r = ns.db.global.probe.main[1]
    assertEqual(r.functions["UnitHPPerStamina(player)"].error, "planted")
    assertEqual(r.items[1].slot, 1)
end)

test("probe_secret_never_stored: a secret becomes the word, wherever it sits", function()
    local restore
    local ns = boot(function(m)
        restore = T.installSecretValue(m)
        m.UnitHPPerStamina = function() return T.secret(10) end
        m.UnitStat = function() return 5, T.secret(6) end
        m.GetInventoryItemLink = function(_, slot)
            if slot == 1 then return HELM end
            if slot == 2 then return T.secret(HELM) end
        end
        m.C_Item.GetItemStats = function() return { ITEM_MOD_INTELLECT_SHORT = T.secret(13) } end
        m.C_TooltipInfo.GetInventoryItem = function()
            local data = tooltipData("Helm")
            data.lines[2].leftText = T.secret("+13 Intellect")
            data.lines[1].leftColor.r = T.secret(1)
            return data
        end
    end)
    local ok, err = pcall(function()
        ns.Slash:OnSlash("probe")
        ns.Slash:OnSlash("probe combat")
    end)
    local r = ns.db.global.probe.main[1]
    local leaked = 0
    walk(ns.db.global.probe, function(v) if T.isSecret(v) then leaked = leaked + 1 end end)
    restore()
    assertTrue(ok, tostring(err))
    -- red under: P.Clean handing a value through without asking IsSecret first
    assertEqual(leaked, 0, "secrets in the saved record")
    assertEqual(r.functions["UnitHPPerStamina(player)"], "secret")
    assertEqual(r.items[1].stats.ITEM_MOD_INTELLECT_SHORT, "secret")
    assertEqual(r.items[1].tooltip.lines[2].leftText, "secret")
    assertEqual(r.items[1].tooltip.lines[1].leftColor.r, "secret")
end)

test("probe: a number the saved file cannot hold is written as a word, and no function gets in", function()
    local ns = boot(function(m)
        m.UnitHPPerStamina = function() return 0 / 0, math.huge, function() end, { f = function() end, x = 1 } end
    end)
    ns.Slash:OnSlash("probe")
    local answer = ns.db.global.probe.main[1].functions["UnitHPPerStamina(player)"]
    assertEqual(answer[1], "nan")
    assertEqual(answer[2], "inf")
    assertEqual(answer[3], "<function>")
    assertEqual(answer[4].x, 1)
    walk(ns.db.global.probe, function(v)
        assertTrue(type(v) == "string" or type(v) == "number" or type(v) == "boolean", "unsaveable " .. type(v))
    end)
end)

test("probe_refused_in_combat: every form refuses on one line and saves nothing", function()
    local ns, m = boot()
    m.__combat = true
    for _, form in ipairs({ "probe", "probe combat", "probe shift" }) do
        m.__resetPrinted()
        ns.Slash:OnSlash(form)
        assertEqual(#m.__printed(), 1, form .. ": " .. said(m))
        assertTrue(has(said(m), "cannot start in combat"), said(m))
    end
    assertEqual(ns.db.global.probe, nil)
    m.__fire("PLAYER_REGEN_DISABLED")
    assertEqual(#m.__timers(), 0, "a refused combat check stayed armed")
end)

test("probe: an unknown word answers the usage line", function()
    local ns, m = boot()
    ns.Slash:OnSlash("probe nonsense")
    assertTrue(has(said(m), "Usage: /rtm probe"), said(m))
    assertEqual(ns.db.global.probe, nil)
end)

test("probe: only the newest five runs are kept", function()
    local ns, m = boot()
    for i = 1, 7 do
        m.date = function() return "run " .. i end
        ns.Slash:OnSlash("probe")
    end
    assertEqual(#ns.db.global.probe.main, 5)
    assertEqual(ns.db.global.probe.main[5].at, "run 7")
end)

test("probe combat: one fight is read twice, as kinds only, and it disarms", function()
    local ns, m = boot(function(m)
        m.UnitHPPerStamina = function() if m.__combat then return T.secret(10) end return 10 end
    end)
    local restore = T.installSecretValue(m)
    ns.Slash:OnSlash("probe combat")
    assertTrue(has(said(m), "Combat check ready"), said(m))
    m.__fire("PLAYER_REGEN_DISABLED")
    m.__combat = true
    m.__fireTimers()
    restore()
    local r = ns.db.global.probe.combat[1]
    assertEqual(r.start.functions["UnitHPPerStamina(player)"], "plain")
    assertEqual(r.during.functions["UnitHPPerStamina(player)"], "secret")
    assertEqual(r.during.functions["GetCritChanceFromStat(2, 100)"], "plain", "the kind, not the value")
    assertEqual(r.during.items[1].lines.lines, 2)
    assertTrue(has(said(m), "Combat check saved"), said(m))
    m.__fire("PLAYER_REGEN_DISABLED")
    assertEqual(#m.__timers(), 0, "one shot")
end)

test("probe combat: a fight that ends too soon says so and waits for the next", function()
    local ns, m = boot()
    ns.Slash:OnSlash("probe combat")
    m.__fire("PLAYER_REGEN_DISABLED")
    m.__fireTimers()
    assertTrue(has(said(m), "ended too soon"), said(m))
    assertEqual(ns.db.global.probe, nil)
    m.__combat = true
    m.__fire("PLAYER_REGEN_DISABLED")
    m.__fireTimers()
    assertEqual(#ns.db.global.probe.combat, 1)
end)

-- One hover and one Shift press: fills before it, then `after` fills once it is down.
local function press(m, before, after)
    for _ = 1, before do m.__fill(m.GameTooltip) m.__clock = m.__clock + 0.2 end
    m.__fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
    for _ = 1, after do m.__clock = m.__clock + 0.1 m.__fill(m.GameTooltip) end
    m.__fill(m.ShoppingTooltip1)
    m.__clock = m.__clock + 1
    m.__fireTimers()
end

test("probe shift: two presses record whether the open tooltip was filled again", function()
    local ns, m = boot()
    ns.Slash:OnSlash("probe shift")
    assertTrue(has(said(m), "Shift check ready"), said(m))
    press(m, 2, 1)
    assertTrue(has(said(m), "Recorded 1 of 2"), said(m))
    press(m, 1, 0)
    local r = ns.db.global.probe.shift[1]
    assertEqual(r.presses[1].fillsBefore, 2)
    assertEqual(r.presses[1].fillsAfter, 1)
    assertTrue(math.abs(r.presses[1].firstFillAfter - 0.1) < 1e-6, tostring(r.presses[1].firstFillAfter))
    assertEqual(r.presses[1].wornFillsAfter, 1)
    assertEqual(r.presses[1].owner, "BagButton1")
    assertEqual(r.presses[1].worn[1].lines[1], "If you replace this item")
    assertEqual(r.presses[2].fillsAfter, 0)
    assertEqual(r.presses[2].firstFillAfter, "none")
    assertTrue(has(said(m), "Shift check saved"), said(m))
    m.__fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
    assertEqual(#m.__timers(), 0, "done: the key is no longer watched")
end)

test("probe shift: another key, a release and a tooltip that is not an item are ignored", function()
    local ns, m = boot()
    ns.Slash:OnSlash("probe shift")
    m.__fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)      -- nothing hovered yet
    m.__fill(m.GameTooltip)
    m.__fire("MODIFIER_STATE_CHANGED", "LCTRL", 1)
    m.__fire("MODIFIER_STATE_CHANGED", "LSHIFT", 0)
    m.__onItem = false
    m.__fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
    assertEqual(#m.__timers(), 0)
end)

test("probe shift: a client with no tooltip callback says so and saves that answer", function()
    local ns, m = boot(function(m) m.TooltipDataProcessor = nil end)
    ns.Slash:OnSlash("probe shift")
    assertTrue(has(said(m), "no item tooltip callback"), said(m))
    assertEqual(ns.db.global.probe.shift[1].error, "no item tooltip callback")
end)

test("probe: turning the addon off drops an armed check", function()
    local ns, m = boot()
    ns.Slash:OnSlash("probe shift")
    ns.Slash:OnSlash("probe combat")
    ns.SetByPath("enabled", false)
    ns.SetByPath("enabled", true)
    m.__fill(m.GameTooltip)
    m.__fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
    m.__fire("PLAYER_REGEN_DISABLED")
    -- red under: P.Disarm left out of NS.STAND_DOWN
    assertEqual(#m.__timers(), 0)
end)

test("probe: without LibKa0s it still saves, and the read-out goes to chat", function()
    local ns, m = dofile("tests/degraded_env.lua")()
    client()(m)
    ns.addon:OnInitialize()
    ns.Slash:OnSlash("probe")
    assertEqual(#ns.db.global.probe.main, 1)
    assertTrue(has(table.concat(m.__quiet, "\n"), "Probe saved"), table.concat(m.__quiet, "\n"))
end)
