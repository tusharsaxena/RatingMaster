-- tests/test_tip_compare.lua — the game's own comparison lines under a worn item: modules/TipCompare.lua and
-- core/CompatCompare.lua, on the tooltip double and a small stand-in for Blizzard's TooltipComparisonManager. The
-- stand-in writes the lines that manager writes, in its order, as read in Blizzard's interface source.
local T = _G.RTM_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local character = dofile("tests/character.lua")
local Tip = dofile("tests/mock_tooltip.lua")

local WORDS = {
    ITEM_DELTA_DESCRIPTION = "If you replace this item, the following stat changes will occur:",
    ITEM_DELTA_MULTIPLE_COMPARISON_DESCRIPTION = "If you replace these items, the following stat changes will occur:",
    ITEM_COMPARISON_SWAP_ITEM_MAINHAND_DESCRIPTION = "Press %s to cycle through your main-hand items.",
    ITEM_COMPARISON_SWAP_ITEM_OFFHAND_DESCRIPTION = "Press %s to cycle through your off-hand items.",
    ITEM_COMPARISON_CYCLING_DISABLED_MSG_MAINHAND = "Visit the Key Bindings menu to cycle your main-hand items.",
    ITEM_COMPARISON_CYCLING_DISABLED_MSG_OFFHAND = "Visit the Key Bindings menu to cycle your off-hand items.",
}
local HEADER, BOTH = WORDS.ITEM_DELTA_DESCRIPTION, WORDS.ITEM_DELTA_MULTIPLE_COMPARISON_DESCRIPTION
local AGILITY, HIT = "|cffff2020-7|r Agility", "|cffff2020-1.6%|r Hit Chance"
local ITEM = { "Old Vest", "+7 Agility", "Equip: Improves your chance to hit by 1.6%." }

-- A game comparing "new" with what is worn. `spec`: method, more (the additional items), delta, with (the line that names
-- the second item), hint, after (lines another addon adds at the end), words, main (the tooltip compared from).
local function open(spec, who, client)
    spec = spec or {}
    local g = { spec = spec, asked = {} }
    who = who or {}
    who.change = function(m)
        for name, text in pairs(spec.words or WORDS) do m[name] = text end
        g.tips = Tip.install(m)
        g.mgr = { SetItemTooltip = function() return true end }
        if not spec.noManager then m.TooltipComparisonManager = g.mgr end
        m.C_TooltipComparison = { GetItemComparisonDelta = function(...)
            g.asked[#g.asked + 1] = { ... }
            if spec.answer then return spec.answer(...) end
            local out = {}
            for i, line in ipairs(spec.delta or { AGILITY, HIT }) do out[i] = line end
            return out
        end }
    end
    g.ns, g.m = character(client or "forever", who)
    g.main = g.tips.tooltip(spec.main or "GameTooltip")
    g.main.shoppingTooltips = { g.tips.tooltip("ShoppingTooltip1"), g.tips.tooltip("ShoppingTooltip2") }
    g.mgr.tooltip, g.mgr.comparisonIndex = g.main, 1
    g.mgr.comparisonItem = { hyperlink = "new" }
    g.mgr.compareInfo = { method = spec.method or 0, item = { guid = "worn1" }, additionalItems = spec.more or {} }
    return g
end

-- What the manager writes on one worn item's tooltip, and then its post-hooks.
local function compare(g, second)
    local spec, tip = g.spec, g.main.shoppingTooltips[second and 2 or 1]
    tip:ClearLines()
    for _, line in ipairs(ITEM) do tip:AddLine(line) end
    if not second or (spec.method or 0) == 0 then
        tip:AddLine(" ")
        tip:AddLine(spec.header or HEADER)
        if spec.with then tip:AddLine(" ") tip:AddLine(spec.with) end
        for _, line in ipairs(spec.delta or { AGILITY, HIT }) do tip:AddLine(line) end
        if spec.hint then tip:AddLine(" ") tip:AddLine(spec.hint) end
    end
    for _, line in ipairs(spec.after or {}) do tip:AddLine(line) end
    local before = {}
    for i, text in ipairs(g.tips.texts(tip)) do before[i] = tostring(text) end      -- a hidden one is no string
    g.full, tip.sets = table.concat(before, "\n"), 0
    g.m.__fireHooks({ target = g.mgr, name = "SetItemTooltip" }, g.mgr, not second)
    return g.tips.texts(tip), tip
end

-- The lines left with something in them, and every line after the item's own must be gone or in `after`.
local function assertGone(lines, after)
    local left = {}
    for _, line in ipairs(lines) do if line ~= "" then left[#left + 1] = line end end
    local want = {}
    for _, line in ipairs(ITEM) do want[#want + 1] = line end
    for _, line in ipairs(after or {}) do want[#want + 1] = line end
    assertEqual(table.concat(left, "\n"), table.concat(want, "\n"))
end

local function assertUntouched(g, second)
    local lines, tip = compare(g, second)
    assertEqual(table.concat(lines, "\n"), g.full)
    assertEqual(tip.sets, 0, "nothing was written")
    assertTrue(#lines > #ITEM, "precondition: there was something to hide")
end

test("hide_only_delta_lines: the game's changes go, and the worn item and other addons' lines stay", function()
    for _, client in ipairs({ "forever", "retail" }) do
        local after = { " ", "Another addon's line" }
        local g = open({ after = after }, nil, client)
        assertGone(compare(g), after)
        local ask = g.asked[1]
        assertTrue(rawequal(ask[1], g.mgr.comparisonItem) and rawequal(ask[2], g.mgr.compareInfo.item), "asked as the game asks")
        assertEqual(ask[3], nil)
        assertEqual(ask[4], false)
    end
end)

test("hide_recolored: changes another addon colored first go all the same", function()
    local g = open()
    local show = "|cffff2020-7|r |cffabd473Agility|r"
    g.spec.answer = function() return { AGILITY, HIT } end
    g.spec.delta = { show, HIT }
    assertGone(compare(g))
    g.spec.delta = { "|cffff2020-8|r |cffabd473Agility|r", HIT }                 -- another amount is not the same line
    assertUntouched(g)
end)

test("hide: the second worn ring loses its own lines, and one the game says nothing under is left alone", function()
    local g = open({ more = { { guid = "worn2" } } })
    assertGone(compare(g, true))
    assertTrue(rawequal(g.asked[1][2], g.mgr.compareInfo.additionalItems[1]), "asked of the second item")
    g = open({ method = 1, more = { { guid = "worn2" } }, header = BOTH })
    assertGone(compare(g))
    assertTrue(rawequal(g.asked[1][3], g.mgr.compareInfo.additionalItems[1]), "a two-hander is against both")
    local _, tip = compare(g, true)
    assertEqual(tip.sets, 0)
    assertEqual(#g.asked, 1)
end)

test("hide_swap_hint: the key hint and the name of the second item go with them", function()
    local more = { { guid = "bag1" }, { guid = "bag2" } }
    for method, hint in pairs({ [2] = "Press SHIFT-C to cycle through your main-hand items.",
                                [3] = WORDS.ITEM_COMPARISON_CYCLING_DISABLED_MSG_OFFHAND }) do
        local g = open({ method = method, more = more, with = "(With |cff0070ddOrb|r equipped in your off-hand)", hint = hint })
        g.mgr.comparisonIndex = 2
        assertGone(compare(g))
        assertTrue(rawequal(g.asked[1][3], more[2]), "the item cycled to")
        assertEqual(g.asked[1][4], true)
    end
    -- A last line that is not the game's hint is somebody else's.
    local g = open({ method = 2, more = more, hint = "Press nothing at all." })
    assertGone(compare(g), { " ", "Press nothing at all." })
end)

test("hide_off_untouched: the switch, the block's switch, General visibility and disable each leave them", function()
    local g = open()
    local profile = g.ns.db.profile
    assertTrue(profile.compare.hideGame, "hidden by default")
    profile.compare.hideGame = false
    assertUntouched(g)
    profile.compare.hideGame, profile.summary.enabled = true, false
    assertUntouched(g)
    profile.summary.enabled = true
    g.ns.SetByPath("visibility", "never")
    assertUntouched(g)
    g.ns.SetByPath("visibility", "always")
    g.ns.SetByPath("enabled", false)
    assertUntouched(g)
    assertEqual(#g.asked, 0, "and the client is asked nothing")
    g.ns.SetByPath("enabled", true)
    assertGone(compare(g))
    local hooks = 0
    for _, hook in ipairs(g.m.__hooks()) do if hook.target == g.mgr then hooks = hooks + 1 end end
    assertEqual(hooks, 1, "hooked once however often the addon is switched on")
end)

test("hide: another addon's tooltip and a forbidden one keep theirs, a chat link's does not", function()
    assertUntouched(open({ main = "SomeAddonsTooltip" }))
    local g = open()
    g.main.shoppingTooltips[1].forbidden = true
    assertUntouched(g)
    assertGone(compare(open({ main = "ItemRefTooltip" })))
end)

test("hide: anything that is not as expected leaves every line", function()
    local odd = {
        ["other numbers"] = { answer = function() return { AGILITY, "|cffff2020-2%|r Hit Chance" } end },
        ["one line more"] = { answer = function() return { AGILITY, HIT, "+1 Spirit" } end },
        ["no answer"] = { answer = function() return nil end },
        ["an empty answer"] = { answer = function() return {} end },
        ["an answer of another kind"] = { answer = function() return "text" end },
        ["an error"] = { answer = function() error("no") end },
        ["other words"] = { header = "Replacing this would change:" },
        ["no words"] = { words = {} },
        ["a method not known"] = { method = 9 },
    }
    for why, spec in pairs(odd) do
        local lines, tip = compare(open(spec))
        assertEqual(tip.sets, 0, why)
        assertEqual(#lines, 7, why)
    end
    for _, field in ipairs({ "tooltip", "comparisonItem", "compareInfo" }) do
        for _, value in ipairs({ false, 4, {} }) do
            local g = open()
            local tip = g.main.shoppingTooltips[1]
            g.mgr[field] = value or nil
            compare(g)
            if field ~= "comparisonItem" or type(value) ~= "table" then assertEqual(tip.sets, 0, field) end
        end
    end
    local g = open({ noManager = true })
    assertFalse(g.ns.TipCompare.Available(), "a client without it has nothing to switch")
    assertTrue(open().ns.TipCompare.Available())
end)

test("hide: the name of the second item counts as one only after a blank line", function()
    local with = "(With |cff0070ddOrb|r equipped in your off-hand)"
    local g = open({ delta = { "Another addon's line", with, AGILITY, HIT }, answer = function() return { AGILITY, HIT } end })
    -- red under: a lastOf that does not ask whether the line under the header is blank, so another addon's goes too
    assertUntouched(g)
    g.spec.delta[1] = " "
    assertGone(compare(g))
end)

test("hide: a hidden value anywhere leaves every line and is never compared", function()
    local function untouched(g, why)
        -- A guard of its own: without one this case fails when its suite runs alone.
        local restore = T.installSecretValue(g.m)
        local ok, _, tip = pcall(compare, g)
        restore()
        assertTrue(ok, why)
        assertEqual(tip.sets, 0, why)
    end
    untouched(open({ answer = function() return { AGILITY, T.secret(HIT) } end }), "a line of the answer")
    untouched(open({ answer = function() return T.secret({}) end }), "the answer")
    untouched(open({ delta = { AGILITY, T.secret(HIT) }, answer = function() return { AGILITY, HIT } end }), "a line on the tooltip")
    untouched(open({ header = T.secret(HEADER) }), "the header")
    for _, field in ipairs({ "comparisonItem", "compareInfo", "comparisonIndex", "tooltip" }) do
        local g = open()
        g.mgr[field] = T.secret(g.mgr[field])
        untouched(g, field)
    end
    for _, field in ipairs({ "method", "item", "additionalItems" }) do
        local g = open()
        g.mgr.compareInfo[field] = T.secret(g.mgr.compareInfo[field])
        untouched(g, field)
    end
end)

test("hide: a tooltip filled again asks the client nothing new, until its numbers move", function()
    local g = open()
    for _ = 1, 5 do assertGone(compare(g)) end
    assertEqual(#g.asked, 1)
    g.spec.delta = { AGILITY }
    assertGone(compare(g))
    assertEqual(#g.asked, 2)
    g.mgr.compareInfo = { method = 0, item = { guid = "worn3" }, additionalItems = {} }
    assertGone(compare(g))
    assertEqual(#g.asked, 3)
    -- Told of twice for one fill, it finds nothing left.
    local tip = g.main.shoppingTooltips[1]
    tip.sets = 0
    g.m.__fireHooks({ target = g.mgr, name = "SetItemTooltip" }, g.mgr, true)
    assertEqual(tip.sets, 0)
end)

test("hide: the manager and its tables are only read", function()
    local g = open({ more = { { guid = "worn2" } } })
    local function frozen(t)
        return setmetatable({}, { __index = t, __newindex = function(_, k) error("wrote " .. tostring(k)) end })
    end
    local before = g.mgr.SetItemTooltip
    local info = g.mgr.compareInfo
    g.mgr.compareInfo = frozen(info)
    g.mgr.comparisonItem = frozen(g.mgr.comparisonItem)
    local keys = 0
    for _ in pairs(g.mgr) do keys = keys + 1 end
    assertGone(compare(g))
    for _ in pairs(g.mgr) do keys = keys - 1 end
    assertEqual(keys, 0)
    assertTrue(rawequal(g.mgr.SetItemTooltip, before), "no function of the game's was replaced")
end)
