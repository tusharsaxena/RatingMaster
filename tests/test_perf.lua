-- tests/test_perf.lua — the perf harness is wired, and every declared bucket is reached by a real
-- bracket (performance).
local T = _G.RTM_TEST
local NS = T.NS
local Tip = dofile("tests/mock_tooltip.lua")
local test, assertTrue, assertEqual = T.test, T.assertTrue, T.assertEqual

test("perf: the perf window's title is the short brand", function()
    -- red under: a perf window titled "Ka0s Rating Master"
    assertEqual(NS.Perf.title, "Rating Master")
end)

test("perf: itemTip and itemAnswer are reached by a hover, gameLines by a comparison, while a capture is on, and by none while it is off", function()
    -- red under: a bucket added to core/PerfSetup.lua with no case here that reaches it
    local tips
    local ns, _, m = T.enableAddon{ mock = function(mock)
        tips = Tip.install(mock)
        mock.TooltipComparisonManager = { SetItemTooltip = function() end }
        mock.C_TooltipComparison = { GetItemComparisonDelta = function() end }
    end }
    local function compared() m.__fireHooks("SetItemTooltip", {}, true) end
    local P, seen = ns.Perf, {}
    P.Note = function(key, _, parent) seen[key] = parent or "top" end
    ns.Answer.For = function() return nil end
    local tip = tips.tooltip("GameTooltip")
    tips.show(tip, "item")
    compared()
    assertEqual(next(seen), nil)
    P.on = true
    tips.show(tip, "item")
    compared()
    P.on = false
    for key in pairs(P.__buckets()) do assertTrue(seen[key] ~= nil, key .. " was never reached") end
    assertEqual(seen.itemTip, "top")
    assertEqual(seen.itemAnswer, "itemTip")
    assertEqual(seen.gameLines, "top")
    assertTrue(#ns.Perf.OnCommand("") > 0, "/rtm perf still answers with its steps")
end)
