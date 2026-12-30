-- tests/test_slash.lua — NS.COMMANDS and the dispatcher (slash-commands).
local T = _G.RTM_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue
local loadDegraded = dofile("tests/degraded_env.lua")

local function names()
    local out = {}
    for i, e in ipairs(NS.COMMANDS) do out[i] = e[1] end
    return out
end

local function indexOf(verb)
    for i, e in ipairs(NS.COMMANDS) do if e[1] == verb then return i end end
end

test("slash: every entry is a positional triple", function()
    for _, e in ipairs(NS.COMMANDS) do
        assertTrue(type(e[1]) == "string" and type(e[2]) == "string" and type(e[3]) == "function",
            "malformed entry " .. tostring(e[1]))
    end
end)

test("slash: the reserved verbs are all present, `skin` directly after `config`", function()
    for _, verb in ipairs({ "help", "config", "skin", "get", "set", "list", "reset", "resetall",
        "version", "debug", "perf", "diagnostics", "enable", "disable" }) do
        assertTrue(indexOf(verb) ~= nil, "missing reserved verb " .. verb .. ": " .. table.concat(names(), ","))
    end
    assertEqual(indexOf("skin"), indexOf("config") + 1, "skin follows config (skinning-§3)")
    assertTrue(indexOf("diag") == nil and indexOf("dump") == nil, "no diagnostics alias (debug-logging-§14)")
end)

test("slash: /rtm test flips test mode and says where it stands", function()
    M.__resetPrinted()
    NS.Slash:OnSlash("test")
    assertTrue(NS.IsTestMode(), "on")
    NS.Slash:OnSlash("test")
    assertTrue(not NS.IsTestMode(), "off")
    local out = M.__printed()
    assertEqual(#out, 2, table.concat(out, "\n"))
    assertTrue(out[1]:find("Test mode is on", 1, true) ~= nil, out[1])
    assertTrue(out[2]:find("Test mode is off", 1, true) ~= nil, out[2])
end)

test("slash: a frameless addon ships no verb for a frame, a window or a simulator", function()
    for _, verb in ipairs({ "show", "hide", "toggle", "lock", "unlock", "sim" }) do
        assertTrue(indexOf(verb) == nil, "/rtm " .. verb)
    end
end)

test("slash: the stub's one library string is pinned to the live major", function()
    local NS2 = loadDegraded()
    T.assertLibraryConstant(NS2.Slash.__disabledLineFormat, "LibKa0s-Slash-1.0", "DISABLED_LINE_FORMAT")
end)

test("slash: on a library-absent load, /rtm enable still lands through writeThrough", function()
    local NS2 = loadDegraded()
    NS2.addon:OnInitialize()
    NS2.Slash:OnSlash("disable")
    assertTrue(NS2.db.profile.enabled == false, "disable wrote through the hollow seam")
    NS2.Slash:OnSlash("enable")
    assertTrue(NS2.db.profile.enabled == true, "enable wrote through the hollow seam")
end)

-- The owner's ruling of 2026-12-30: /rtm and /ratingmaster, because /rm is Ka0s Range Master's.
local function bootWithSlashTables()
    return T.enableAddon{ mock = function(m) m.SlashCmdList, m.hash_SlashCmdList = {}, {} end }
end

test("slash_rtm_registered: /rtm and /ratingmaster both reach the dispatcher", function()
    local _, m = bootWithSlashTables()
    assertTrue(m.SlashCmdList.ACECONSOLE_RTM ~= nil, "/rtm registered")
    assertTrue(m.SlashCmdList.ACECONSOLE_RATINGMASTER ~= nil, "/ratingmaster registered")
    for _, command in ipairs({ "rtm", "ratingmaster" }) do
        m.__resetPrinted()
        m.LibStub("AceConsole-3.0"):__slash(command, "version")
        local out = table.concat(m.__printed(), "\n")
        -- red under: a command registered onto anything but the dispatcher
        assertTrue(out:find("0.1.0", 1, true) ~= nil, "/" .. command .. " version answered: " .. out)
    end
end)

test("slash_rm_not_registered: /rm is left to Ka0s Range Master", function()
    local _, m = bootWithSlashTables()
    -- red under: a "/rm" alias in settings/Slash.lua
    assertEqual(m.SlashCmdList.ACECONSOLE_RM, nil, "no /rm handler")
    for key in pairs(m.SlashCmdList) do
        for i = 1, 5 do
            local alias = m["SLASH_" .. key .. i]
            assertTrue(type(alias) ~= "string" or alias:lower() ~= "/rm", tostring(key) .. " spells /rm")
        end
    end
    for _, line in ipairs(NS.Slash:HelpRows()) do
        assertTrue(not tostring(line):find("/rm ", 1, true), "help names /rm: " .. tostring(line))
    end
end)
