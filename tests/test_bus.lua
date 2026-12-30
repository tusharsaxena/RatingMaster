-- tests/test_bus.lua — the message catalog (architecture-§4).
local T = _G.RTM_TEST
local NS = T.NS
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

test("bus: each message is declared once, PascalCase on the wire", function()
    assertEqual(NS.MSG.TEST_MODE_CHANGED, "Ka0s_RatingMaster_TestModeChanged")
    assertEqual(NS.MSG.SETTINGS_CHANGED, "Ka0s_RatingMaster_SettingsChanged")
end)

test("bus: every settings write is told once with its path, and a profile's reset without one", function()
    local target, heard = NS.NewBusTarget(), {}
    target:RegisterMessage(NS.MSG.SETTINGS_CHANGED, function(_, path) heard[#heard + 1] = path or "all" end)
    NS.SetByPath("summary.decimals", 1)
    NS.SetByPath("no.such.row", 1)
    NS.ApplyDefault(NS.FindSchemaRow("summary.decimals"))
    NS.db:ResetProfile()
    target:UnregisterAllMessages()
    NS.db.profile.skin.pickerSeen = true
    NS.HideSkinPicker()
    assertEqual(table.concat(heard, ","), "summary.decimals,summary.decimals,all")
end)

test("bus: the catalog is strict, so a misspelled constant raises instead of going silent", function()
    local ok = pcall(function() return NS.MSG.TEST_MODE_CHANGD end)
    assertTrue(not ok, "NS.MSG.TEST_MODE_CHANGD answered instead of raising")
end)

test("bus: a subscriber on its own target receives a published message", function()
    local target = NS.NewBusTarget()
    local got
    target:RegisterMessage(NS.MSG.TEST_MODE_CHANGED, function(_, on) got = on end)
    NS.bus:SendMessage(NS.MSG.TEST_MODE_CHANGED, true)
    assertEqual(got, true)
    target:UnregisterAllMessages()
end)
