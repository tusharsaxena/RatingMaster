-- tests/test_testmode.lua — test mode's one switch (preview-mode) and General visibility's answer.
local T = _G.RTM_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local function inCombat(on, fn)
    local real = M.InCombatLockdown
    M.InCombatLockdown = function() return on end
    local ok, err = pcall(fn)
    M.InCombatLockdown = real
    if not ok then error(err, 0) end
end

test("testmode: every turn is announced once, with the new state", function()
    local target, heard = NS.NewBusTarget(), {}
    target:RegisterMessage(NS.MSG.TEST_MODE_CHANGED, function(_, on) heard[#heard + 1] = tostring(on) end)
    NS.ToggleTestMode()
    NS.ToggleTestMode()
    NS.ToggleTestMode()
    NS.addon:OnEnterCombat()
    NS.addon:OnEnterCombat()
    target:UnregisterAllMessages()
    -- red under: a combat end that flips the flag and tells nobody, or tells everybody twice
    assertEqual(table.concat(heard, ","), "true,false,true,false")
    assertTrue(not NS.IsTestMode(), "combat ended it")
end)

test("testmode: it refuses to start in combat, on one line, and stays off", function()
    M.__resetPrinted()
    inCombat(true, function() NS.Slash:OnSlash("test") end)
    assertTrue(not NS.IsTestMode(), "still off")
    local out = M.__printed()
    assertEqual(#out, 1, table.concat(out, "\n"))
    assertTrue(out[1]:find("Test mode cannot start in combat.", 1, true) ~= nil, out[1])
end)

test("testmode: the Master-controls row reads and writes the same mode, and stores nothing", function()
    M.__resetSvWrites()
    NS.SetByPath("state.testMode", true)
    assertTrue(NS.IsTestMode(), "the row turned it on")
    assertEqual(NS.GetSetting("state.testMode"), true)
    NS.SetByPath("state.testMode", false)
    assertTrue(not NS.IsTestMode(), "and off")
    assertEqual(#M.__svWrites(), 0, "test mode is session-only")
end)

test("visibility: each of the four values answers in and out of combat", function()
    local want = { always = "yes yes", inCombat = "no yes", outOfCombat = "yes no", never = "no no" }
    for value, answer in pairs(want) do
        NS.SetByPath("visibility", value)
        local out = {}
        for i, combat in ipairs({ false, true }) do
            inCombat(combat, function() out[i] = NS.MayShow() and "yes" or "no" end)
        end
        -- red under: a visibility read that ignores the combat state
        assertEqual(table.concat(out, " "), answer, value)
    end
    NS.SetByPath("visibility", "always")
end)

test("visibility: nothing may show while the addon is off", function()
    NS.SetByPath("enabled", false)
    local off = NS.MayShow()
    NS.SetByPath("enabled", true)
    assertEqual(off, false)
    assertEqual(NS.MayShow(), true)
end)
