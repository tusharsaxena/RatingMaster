local addonName, NS = ...
-- core/PerfSetup.lua — NS.Perf from LibKa0s-Perf-1.0 (performance): the declared buckets, the
-- capture ring RatingMasterPerfDB, and the `perf` verb's act. No `decorate` hook: the library draws
-- the panel's close control from addonName.
--
-- A module that adds a bucket declares its key in `buckets` and brackets the path in the gated shape
-- (performance-§2); tests/test_perf.lua has to reach it.
--
-- LOAD-BEARING: hands NS.Lifecycle (core/LifecycleSetup.lua) to the library at FILE SCOPE.

local lib = LibStub and LibStub("LibKa0s-Perf-1.0", true)
if not lib then
    NS.Perf = {
        on        = false,
        suspended = false,
        Note      = function() end,
        OnCommand = function()
            return { NS.L["%s, so performance measurement is unavailable."]:format(NS.LIBKA0S_MISSING) }
        end,
    }
    return
end

NS.Perf = lib:New({
    name      = addonName,
    addonName = addonName,
    title     = NS.Constants.BRAND_SHORT,   -- the perf window's title: the bare addon name
    slash     = "/rtm",
    version   = NS.version,
    sv        = addonName .. "PerfDB",
    buckets   = {
        { key = "itemTip" },                          -- modules/ItemTip.lua, one fill of an item tooltip (its Guard)
        { key = "itemAnswer", within = "itemTip" },   -- NS.Answer.For inside it: reading, converting, comparing
        { key = "gameLines" },                        -- modules/TipCompare.lua, the game's changes under one worn item
    },
    -- The stand-down latch: a capture holds `perf`, which is the same teardown as `disabled`.
    lifecycle = NS.Lifecycle,
    log = function(line)
        if NS.DebugLog and NS.DebugLog.Add then NS.DebugLog:Add("Perf", line) else NS.Print(line) end
    end,
    print   = function(line) NS.Print(line) end,
    showLog = function()
        if NS.DebugLog and NS.DebugLog.Show and not NS.DebugLog:IsShown() then NS.DebugLog:Show() end
    end,
})
