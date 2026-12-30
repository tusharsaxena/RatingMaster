local _, NS = ...
-- settings/Slash.lua — the ordered NS.COMMANDS table and the LibKa0s-Slash-1.0 dispatcher
-- (slash-commands-§1). NS.Slash IS the dispatcher instance.
local L = NS.L

local SlashLib = LibStub and LibStub("LibKa0s-Slash-1.0", true)
local cli   -- built below, once NS.COMMANDS exists; the handlers reach it at CALL time

local function echo(path) cli:CliGet(path) end

local function setAndEcho(path, value)
    local ok, err = NS.SetByPath(path, value)
    if ok == false then NS.Print(tostring(err)) return end
    echo(path)
end

local function runPerf(rest)
    for _, line in ipairs(NS.Perf.OnCommand(rest or "")) do NS.Print(line) end
end

local function runResetAll()
    if StaticPopup_Show and StaticPopupDialogs.RATINGMASTER_RESET_ALL then
        StaticPopup_Show("RATINGMASTER_RESET_ALL")
    else
        NS.Helpers.RestoreAllDefaults()
        NS.Print(L["All settings reset to defaults."])
    end
end

-- The one test mode handler, plus a line saying where it stands: nothing is drawn yet, so without it the
-- command would look dead. NS.ToggleTestMode prints its own refusals.
local function runTest()
    local was = NS.IsTestMode()
    local on = NS.ToggleTestMode()
    if on == was then return end
    NS.Print(on and L["Test mode is on. This version has no preview to show yet."] or L["Test mode is off."])
end

-- Positional triples {name, desc, fn}. `skin` sits directly after `config` (skinning-§3). Every
-- example names /rtm, the primary.
NS.COMMANDS = {
    {"help",        L["List available commands"],                 function() cli:PrintHelp() end},
    {"config",      L["Open the settings panel"],                 function() NS.OpenOptionsPanel() end},
    {"skin",        L["Choose a skin: open the skin picker"],     function() NS.RunSkinVerb() end},
    {"test",        L["Turn test mode on or off"],                function() runTest() end},
    {"enable",      L["Turn the addon on"],                       function() setAndEcho("enabled", true) end},
    {"disable",     L["Turn the addon off \226\128\148 `/rtm enable` turns it back on"],
                                                                  function() setAndEcho("enabled", false) end},
    {"list",        L["List every setting and its current value"], function() cli:CliList() end},
    {"get",         L["Print a setting's current value \226\128\148 `/rtm get <path>`"],
                                                                  function(rest) cli:CliGet(rest) end},
    {"set",         L["Set a setting \226\128\148 `/rtm set <path> <value>` (try /rtm list)"],
                                                                  function(rest) cli:CliSet(rest) end},
    {"reset",       L["Reset one setting to its default \226\128\148 `/rtm reset <path>`"],
                                                                  function(rest) cli:CliReset(rest) end},
    {"resetall",    L["Reset this profile to defaults"],          function() runResetAll() end},
    {"debug",       L["Toggle the debug console \226\128\148 `on`/`off` enable/disable logging"],
        function(rest)
            -- DebugVerb tests `diagnostics` FIRST, then on/off; any other word toggles the window.
            if not NS.DebugLog:DebugVerb(rest) then NS.DebugLog:Toggle() end
        end},
    {"diagnostics", L["Write the diagnostics report to the debug console"],
                                                                  function() NS.DebugLog:RunDiagnostics() end},
    {"perf",        L["Measure performance \226\128\148 try `/rtm perf` for the workflow"],
                                                                  function(rest) runPerf(rest) end},
    {"probe",       L["Record what this client answers \226\128\148 also `/rtm probe combat` and `/rtm probe shift`"],
                                                                  function(rest) NS.Probe.Verb(rest) end},
    {"version",     L["Print the addon version"],                 function() cli:CliVersion() end},
}

-- The chat commands (slash-commands-§1): /rtm and /ratingmaster. Never /rm: that is Ka0s Range Master's.
local SLASH, SLASH_LONG = "/rtm", "/ratingmaster"

if not SlashLib then
    -- Degrade, never error: the host's own minimal routing (sanctioned, slash-commands-§1). The
    -- schema CLI verbs NAME the missing library. The one library string carried is
    -- DISABLED_LINE_FORMAT, pinned against the live major by tests/test_slash.lua.
    local DISABLED_LINE_FORMAT = "%s is disabled \226\128\148 enable it with |cFFFFFF00%s|r"
    local function absent(verb)
        return function()
            NS.Print(L["%s is unavailable: the LibKa0s library did not load."]:format(SLASH .. " " .. verb))
        end
    end
    local function rows(indent)
        local out = {}
        for i, e in ipairs(NS.COMMANDS) do out[i] = indent .. SLASH .. " " .. e[1] .. "  " .. e[2] end
        return out
    end
    cli = {
        __disabledLineFormat = DISABLED_LINE_FORMAT,
        OnSlash = function(self, msg)
            local name, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
            name = (name or ""):lower()
            if name == "" then return NS.OpenOptionsPanel() end
            for _, e in ipairs(NS.COMMANDS) do
                if e[1] == name then return e[3](rest or "") end
            end
            NS.Print(L["unknown command '%s'"]:format(name))
            self:PrintHelp()
        end,
        PrintHelp = function()
            NS.Print(L["v%s slash commands"]:format(NS.Version()))
            for _, line in ipairs(rows("  ")) do NS.Print(line) end
        end,
        HelpHeader      = function() return L["v%s slash commands"]:format(NS.Version()) end,
        HelpRows        = function() return rows("  ") end,
        LandingRows     = function() return rows("") end,
        DisabledLine    = function() return DISABLED_LINE_FORMAT:format(NS.Constants.BRAND, SLASH .. " enable") end,
        -- Slash 24 (LibKa0s v1.129.0): the perf-hold refusal line; nothing holds perf without the library.
        PerfHeldLine    = function() return L["Not available during a performance capture."] end,
        CliList         = absent("list"),
        CliGet          = absent("get"),
        CliSet          = absent("set"),
        CliReset        = absent("reset"),
        CliResetAll     = absent("resetall"),
        CliProfile      = absent("profile"),
        ProfileSwitch   = function() absent("profile")() return false end,
        CliVersion      = function() NS.Print("v" .. NS.Version()) end,
        BuildListLines  = function() return {} end,
        SetRowAnnotator = function() end,
        Text            = function(_, key) return key end,
    }
else
    cli = SlashLib:New({
        slash        = SLASH,
        slashAliases = { SLASH_LONG },
        commands     = NS.COMMANDS,                       -- passed IN, never owned by the library
        aliases      = { options = "config" },
        -- The disabled gate (slash-commands-§7): every verb but the live ones refuses on one line.
        isEnabled    = function() return not NS.Lifecycle:IsHeld(NS.HOLD_DISABLED) end,
        -- The perf hold (Slash 24, LIB-ABT-6): under it alone a feature verb answers the capture line
        -- before its handler runs; the disabled line wins when both holds are taken.
        isPerfHeld   = function() return NS.Lifecycle:IsHeld(NS.HOLD_PERF) end,
        brandName    = NS.Constants.BRAND,
        print        = function(line) NS.Print(line) end,
        version      = NS.Version,
        get          = function(path) return NS.GetSetting(path) end,
        set          = function(path, v) return NS.SetByPath(path, v) end,
        findRow      = function(path) return NS.FindSchemaRow(path) end,
        applyDefault = function(row) return NS.ApplyDefault(row) end,
        allRows      = function() return NS.OfferedRows() end,
        -- A `map` is a table of tables, which the library's formatter has no words for.
        format       = function(row, value)
            return row and row.type == "map" and NS.ShownValue(row, value) or SlashLib.FormatValue(row, value)
        end,
        groupKey     = function(row) return row.page end,
        bulkBegin    = NS.SchemaRuntime.BulkBegin,
        bulkEnd      = NS.SchemaRuntime.BulkEnd,
        -- The dispatcher's own refusals land in the console as [Cmd] lines (debug-logging-§4).
        debug        = function(tag, message) NS.Debug(tag, "%s", message) end,
    })
end

NS.Slash = cli

--- /rtm and /ratingmaster, both onto one dispatcher. Called from OnInitialize.
function NS.RegisterSlash()
    local function dispatch(msg) cli:OnSlash(msg) end
    NS.addon:RegisterChatCommand(SLASH:sub(2), dispatch)
    NS.addon:RegisterChatCommand(SLASH_LONG:sub(2), dispatch)
end
