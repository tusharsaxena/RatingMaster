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

-- One tree with one talent of two ranks, one of them bought.
local function installTalents(m)
    m.C_ClassTalents = { GetActiveConfigID = function() return 7 end }
    m.C_Traits = {
        GetConfigInfo = function(config) return config == 7 and { treeIDs = { 70 } } or nil end,
        GetGroupDisplayInfoByTreeID = function() return { { groupID = 701 } } end,
        GetGroupCurrencyInfo = function(_, ids) return { { groupID = ids[1], spent = 1 } } end,
        GetTreeNodes = function() return { 7000, 7001 } end,
        GetNodeInfo = function(_, node)
            if node == 7000 then return { ID = 0 } end      -- the client's answer for a node it does not show
            return { ID = node, activeRank = 1, ranksPurchased = 1, groupIDs = { 701 },
                     activeEntry = { entryID = 71, rank = 1 }, entryIDs = { 71 } }
        end,
        GetEntryInfo = function(_, entry) return entry == 71 and { definitionID = 72, maxRanks = 2 } or nil end,
        GetDefinitionInfo = function(definition) return definition == 72 and { spellID = 73 } or nil end,
    }
    m.C_Spell = m.C_Spell or {}
    m.C_Spell.GetSpellName = function(spell) return spell == 73 and "Planted Talent" or nil end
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
        installTalents(m)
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

-- The tooltip's warm-up (modules/ItemTip.lua) is not the probe's.
local function dropTimers(ns) ns.addon:CancelAllTimers() end

local function boot(change)
    local ns, m = T.enableAddon{ mock = client(change) }
    m.__resetPrinted()
    dropTimers(ns)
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
    assertEqual(#r.compare.items[1].byLink.more, 0, "one worn item, one comparison")
    local tree = r.talents.trees[1]
    assertEqual(tree.tree, 70)
    assertEqual(tree.spent[1].spent, 1)
    assertEqual(#tree.talents, 1, "the hidden node is left out")
    local row = tree.talents[1]
    assertEqual(row.node, 7001)
    assertEqual(row.ranks, 1)
    assertEqual(row.bought, 1)
    -- red under: a misspelled entryIDs, definitionID or spellID, which leaves the tree without its spells
    assertEqual(row.entries[1].entry, 71)
    assertEqual(row.entries[1].spell, 73)
    assertEqual(row.entries[1].name, "Planted Talent")
    assertEqual(row.entries[1].maxRanks, 2)
    assertEqual(r.strings.ITEM_MOD_PLANTED, "%c%s Planted")
    assertEqual(r.constants.CR_PLANTED, 77)
    assertTrue(has(said(m), "Probe saved. Type /reload"), said(m))
end)

test("probe: a ring compared one to one is asked against every worn ring, a two-hander once", function()
    local method = 0
    local ns = boot(function(m)
        m.C_TooltipComparison = {
            GetItemComparisonInfo = function()
                return { method = method, item = { guid = "ring 1" }, additionalItems = { { guid = "ring 2" } } }
            end,
            GetItemComparisonDelta = function(_, worn, second)
                return { "+5 for " .. worn.guid .. (second and " with " .. second.guid or "") }
            end,
        }
    end)
    ns.Slash:OnSlash("probe")
    method = 1
    ns.Slash:OnSlash("probe")
    local single = ns.db.global.probe.main[1].compare.items[1].byLink
    local both = ns.db.global.probe.main[2].compare.items[1].byLink
    assertEqual(single.delta[1], "+5 for ring 1")
    -- red under: only info.item asked, while the game fills the second worn tooltip too
    assertEqual(#single.more, 1)
    assertEqual(single.more[1][1], "+5 for ring 2")
    assertEqual(both.delta[1], "+5 for ring 1 with ring 2")
    assertEqual(#both.more, 0)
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

test("probe combat: a read that raises is saved as its error, and the rest is kept", function()
    local ns, m = boot(function(m)
        m.C_TooltipInfo.GetInventoryItem = function()
            if not m.__combat then return tooltipData("Helm") end
            return setmetatable({}, { __index = function() error("no access", 0) end })
        end
    end)
    ns.Slash:OnSlash("probe combat")
    m.__combat = true
    m.__fire("PLAYER_REGEN_DISABLED")
    m.__fireTimers()
    -- red under: a part of P.CombatKinds run outside pcall, which lost the record and said nothing
    local r = ns.db.global.probe.combat[1]
    assertEqual(r.start.items[1].lines.error, "no access")
    assertEqual(r.during.items[1].lines.error, "no access")
    assertEqual(r.during.items[1].stats, "plain")
    assertTrue(has(said(m), "Combat check saved"), said(m))
end)

test("probe combat: a part that cannot run at all still leaves the other parts", function()
    local ns, m = boot()
    ns.Probe.SheetReads = function() error("planted", 0) end
    ns.Slash:OnSlash("probe combat")
    m.__combat = true
    m.__fire("PLAYER_REGEN_DISABLED")
    m.__fireTimers()
    local r = ns.db.global.probe.combat[1]
    assertEqual(r.during.sheet.error, "planted")
    assertEqual(r.during.functions["UnitHPPerStamina(player)"], "plain")
end)

-- One hover over the item named `name` ("Helm" is the worn one) and one Shift press: fills before it, then
-- `after` fills once it is down.
local function press(m, before, after, name)
    local data = tooltipData(name)
    data.hyperlink = "item:" .. name
    for _ = 1, before do m.__fill(m.GameTooltip, data) m.__clock = m.__clock + 0.2 end
    m.__fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
    for _ = 1, after do m.__clock = m.__clock + 0.1 m.__fill(m.GameTooltip, data) end
    m.__fill(m.ShoppingTooltip1)
    m.__clock = m.__clock + 1
    m.__fireTimers()
end

test("probe shift: two presses record whether the open tooltip was filled again", function()
    local ns, m = boot()
    ns.Slash:OnSlash("probe shift")
    assertTrue(has(said(m), "Shift check ready"), said(m))
    press(m, 2, 1, "Chest")
    assertTrue(has(said(m), "Recorded 1 of 2"), said(m))
    press(m, 1, 0, "Helm")
    local r = ns.db.global.probe.shift[1]
    assertEqual(r.presses[1].fillsBefore, 2)
    assertEqual(r.presses[1].fillsAfter, 1)
    assertTrue(math.abs(r.presses[1].firstFillAfter - 0.1) < 1e-6, tostring(r.presses[1].firstFillAfter))
    assertEqual(r.presses[1].wornFillsAfter, 1)
    assertEqual(r.presses[1].owner, "BagButton1")
    assertEqual(r.presses[1].worn[1].lines[1], "If you replace this item")
    -- red under: nothing in the record that says which item each press was on
    assertEqual(r.presses[1].item.guid, "Item-Chest")
    assertEqual(r.presses[1].item.link, "item:Chest")
    assertEqual(r.presses[1].onWorn, false)
    assertEqual(r.presses[2].item.guid, "Item-Helm")
    assertEqual(r.presses[2].onWorn, true)
    assertEqual(r.presses[2].fillsAfter, 0)
    assertEqual(r.presses[2].firstFillAfter, "none")
    assertTrue(has(said(m), "Shift check saved"), said(m))
    m.__fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
    assertEqual(#m.__timers(), 0, "done: the key is no longer watched")
end)

test("probe shift: a press on the wrong kind of item says so and is not counted", function()
    local ns, m = boot()
    ns.Slash:OnSlash("probe shift")
    press(m, 1, 0, "Helm")
    assertTrue(has(said(m), "You are wearing that item"), said(m))
    press(m, 1, 0, "Chest")
    assertTrue(has(said(m), "Recorded 1 of 2"), said(m))
    press(m, 1, 0, "Chest")
    -- red under: the second press taken on any item, as twice on the same bag item
    assertTrue(has(said(m), "You are not wearing that item"), said(m))
    assertEqual(ns.db.global.probe, nil)
    press(m, 1, 0, "Helm")
    assertEqual(#ns.db.global.probe.shift[1].presses, 2)
end)

test("probe shift: an item the client will not name is still recorded, as unknown and with no secret", function()
    local ns, m = boot()
    local restore = T.installSecretValue(m)
    ns.Slash:OnSlash("probe shift")
    for _ = 1, 2 do
        m.__fill(m.GameTooltip, { guid = T.secret("Item-Chest"), hyperlink = T.secret("item:Chest") })
        m.__fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
        m.__fireTimers()
    end
    local leaked = 0
    walk(ns.db.global.probe, function(v) if T.isSecret(v) then leaked = leaked + 1 end end)
    restore()
    local presses = ns.db.global.probe.shift[1].presses
    assertEqual(leaked, 0)
    assertEqual(presses[1].item.guid, "secret")
    assertEqual(presses[2].onWorn, "unknown")
    -- red under: a missing GUID read as "not worn", which would refuse the second press forever
    assertEqual(ns.Probe.IsWorn("nil"), "unknown")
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
    dropTimers(ns)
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
