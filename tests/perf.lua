-- tests/perf.lua — offline perf scenarios (performance-§9) and the frame-budget checks
-- (performance-§13). OUTSIDE the green gate: timings are for orientation within one run, never
-- across machines. Run: lua tests/perf.lua [--out path.json] [--label text] (either client profile).

local Loader     = dofile("tests/_kit/loader.lua")
local PB         = dofile("tests/_kit/perf_budget.lua")
local buildMocks = dofile("tests/wow_mock.lua")
Loader.addonName = "RatingMaster"

local opts = { out = nil, label = "offline" }
do
    local i = 1
    while arg and arg[i] do
        if arg[i] == "--out" then opts.out = arg[i + 1]; i = i + 2
        elseif arg[i] == "--label" then opts.label = arg[i + 1] or opts.label; i = i + 2
        else
            io.stderr:write("usage: lua tests/perf.lua [--out path] [--label text]\n")
            os.exit(2)
        end
    end
end

local mocks, NS = buildMocks(), {}
Loader.loadAll(Loader.libKa0sFiles(), NS, mocks)
Loader.loadAll(Loader.tocFiles("RatingMaster.toc"), NS, mocks)
NS.addon:OnInitialize()
NS.db.profile.skin.pickerSeen = true
NS.addon:OnEnable()

-- THE FRAME BUDGETS (performance-§13). What can take a frame here is test mode's start and end, a change of a setting
-- or of your numbers while its preview is up, and the diagnostics report. CEILINGS: the figures measured when the scenarios
-- were added (2026-12-30, both client profiles) plus about 2%, bytes rounded up to the next 100 and
-- API calls up. A figure that has to grow moves its row in the same commit, and the commit says why.
-- 2026-12-30, RM-SCORE: the report gained its two upgrade-figure lines, 66700 -> 68600 bytes. Your character is read
-- once before the checks: that is not the report's own work.
-- 2026-12-30, RM-HIDE: one more line, the game's own changes found and hidden, 68600 -> 70600 bytes.
-- 2026-12-30, RM-PREV: turning test mode on builds the live preview and draws a sample, where it was a flag and a message:
-- 100 bytes and 2 calls -> 628500 and 197 (the first time, which builds the window; a tenth of the bytes after it).
-- A change of a setting while it is up is the new row, previewRedraw.
-- 2026-12-30, RM-VFY-M4: the preview follows your numbers too, one drawing a frame: previewValues.
-- 2026-12-30, RM-PERF: the stat lists and the block's colors are kept, so all four fell: redraw 67100 -> 60900 bytes and
-- 45 -> 17 calls, values 68200 -> 60900 and 72 -> 46, test mode 628500 -> 627400 and 197 -> 181.
-- 2026-12-30, RM-FB-02: an item's line says every result of its stat where it said two (the owner's ruling), and the block
-- names what you wear: redraw and values 60900 -> 69000 bytes, test mode 627400 -> 639600. Re-pinned the same day for use
-- effects: one more switch on the Upgrade figure page (widgets 6 -> 9, about 25 KB), and redraw and values 69000 -> 70500.
-- 2026-12-30, RM-FB-03: the badge is a frame of seven pieces that fits its words, made once a tooltip: test mode's first
-- drawing 639600 -> 655600 bytes and 181 -> 186 calls. A later hover makes none of it.
NS.Context.Get()
local api = PB.countCalls(mocks)
local B = PB.new{ counters = { api = api.count } }
B:transition("testModeToggle", function() NS.ToggleTestMode() end, { iters = 50, ceilings = { bytes = 655600, api = 186 } })
if not NS.IsTestMode() then NS.ToggleTestMode() end
B:frame("previewRedraw", function() NS.bus:SendMessage(NS.MSG.SETTINGS_CHANGED, "summary.layout") end,
    { iters = 50, ceilings = { bytes = 79400, api = 17 } })
B:frame("previewValues", function()
    NS.addon:OnCharacterValues("UNIT_STATS", "player")
    NS.addon:OnPreviewCharacter()                        -- what the frame after it draws
end, { iters = 50, ceilings = { bytes = 79400, api = 46 } })
if NS.IsTestMode() then NS.ToggleTestMode() end
B:frame("reportDiagnostics", function() NS.DebugLog:BuildDiagnostics() end, { iters = 20, ceilings = { bytes = 70600, api = 6 } })
if NS.IsTestMode() then NS.ToggleTestMode() end

-- THE HOVERS (tests/perf_hover.lua), each on a character, items and strings of its own.
local function newAddon(change)
    local m, ns = buildMocks(), {}
    change(m)
    _G.RatingMasterDB, _G.RatingMasterPerfDB = nil, nil      -- the kit's AceDB finds its table by name in the real _G
    Loader.loadAll(Loader.libKa0sFiles(), ns, m)
    Loader.loadAll(Loader.tocFiles("RatingMaster.toc"), ns, m)
    ns.addon:OnInitialize()
    ns.db.profile.skin.pickerSeen = true
    ns.addon:OnEnable()
    return ns, m
end
-- Measured 2026-12-30 (RM-PERF) plus about 2%, by client, since WoW Forever has twice Retail's stats and a talent walk. The
-- first four are for all the hovers of an iteration: 8, 30 and 8. hover_repeat measured 694 bytes in 500 hovers.
-- 2026-12-30, RM-FB-02: every result of a stat on the item's lines, so the first hover of an item writes more text: bytes up by
-- 6 to 8% on Retail and 8 to 11% on WoW Forever, calls as they were. A repeat hover is unchanged.
-- 2027-01-02, SC-06: the names of the stats in color, so the same hovers write longer strings: bytes up by 1 to 4%, and the
-- preview's by 10%. The skin is asked for its gray once an item and no longer once a line: calls down by a third and more.
local HOVER_CEILINGS = os.getenv("KA0S_KIT_CLIENT") == "forever" and {
    words_step      = { bytes = 528200, api = 13, steps = 12 },
    hover_first     = { bytes = 911600, api = 155 },
    hover_bag_sweep = { bytes = 3129900, api = 609 },
    gear_change     = { bytes = 994400, api = 939 },
    hover_repeat    = { bytes = 6144, api = 0 },
} or {
    words_step      = { bytes = 156100, api = 0, steps = 4 },
    hover_first     = { bytes = 706800, api = 82 },
    hover_bag_sweep = { bytes = 2278400, api = 285 },
    gear_change     = { bytes = 776800, api = 784 },
    hover_repeat    = { bytes = 6144, api = 0 },
}
local hoverRows, hoverApi = dofile("tests/perf_hover.lua")(B, PB, newAddon, HOVER_CEILINGS)
-- THE SETTINGS PAGES this addon draws itself (tests/perf_settings.lua), on an addon of their own. Measured 2026-12-30
-- (RM-GATE) plus about 2%, by client; widgets, which no run changes, exact. The rows of Stats past the first 16 stop at 5 ms
-- a step by the real clock, so on WoW Forever their steps vary (3 or 4), and each one asks the clock 3 times: 172 calls plus room
-- for nine steps.
local SETTINGS_CEILINGS = os.getenv("KA0S_KIT_CLIENT") == "forever" and {
    statsOpen     = { bytes = 1198800, api = 106, widgets = 25 },
    statsRows     = { bytes = 2580200, api = 200, widgets = 28 },
    statsRedraw   = { bytes = 176400, api = 10, widgets = 7 },
    upgradeOpen   = { bytes = 175600, api = 7, widgets = 9 },
    weightsTab    = { bytes = 1297200, api = 10, widgets = 122 },
    weightsRedraw = { bytes = 1355600, api = 10, widgets = 122 },
    colorsOpen    = { bytes = 2123700, api = 5, widgets = 216 },
    colorsRedraw  = { bytes = 2293300, api = 2, widgets = 214 },
} or {
    statsOpen     = { bytes = 1188100, api = 104, widgets = 25 },
    statsRows     = { bytes = 468600, api = 35, widgets = 5 },
    statsRedraw   = { bytes = 131600, api = 8, widgets = 7 },
    upgradeOpen   = { bytes = 168400, api = 7, widgets = 9 },
    weightsTab    = { bytes = 831800, api = 8, widgets = 78 },
    weightsRedraw = { bytes = 848700, api = 8, widgets = 78 },
    colorsOpen    = { bytes = 1182400, api = 5, widgets = 118 },
    colorsRedraw  = { bytes = 1235000, api = 2, widgets = 116 },
}
dofile("tests/perf_settings.lua")(B, PB, newAddon, SETTINGS_CEILINGS)
local budgetsOver = B:finish(true)
print("")

-- api/iter: calls of the client's global functions (and C_* members) per iteration, through the
-- budget checks' own counter (PB.countCalls, still wrapping the mock). Frame methods are not counted.
local function measure(name, iters, fn, calls)
    calls = calls or api
    collectgarbage("collect")
    local kb0, t0, c0 = collectgarbage("count"), os.clock(), calls.count()
    for _ = 1, iters do fn() end
    local ms = (os.clock() - t0) * 1000 / iters
    local bytes = math.max(0, (collectgarbage("count") - kb0) * 1024 / iters)
    return { name = name, iters = iters, ms = ms, api = (calls.count() - c0) / iters, bytes = bytes }
end

local rows = {
    -- A settings read through the seam, the shape every per-hover read takes.
    measure("settingsRead", 10000, function() return NS.GetSetting("visibility") end),
    -- The question every tooltip pass asks first.
    measure("mayShow", 10000, function() return NS.MayShow() end),
}
for _, row in ipairs(hoverRows) do rows[#rows + 1] = measure(row[1], row[2], row[3], hoverApi) end

print(("Ka0s Rating Master — offline perf  (v%s, label '%s')"):format(NS.Version(), opts.label))
print("")
print(("%-22s %8s %12s %12s %12s"):format("scenario", "iters", "ms/iter", "api/iter", "bytes/iter"))
for _, r in ipairs(rows) do
    print(("%-22s %8d %12.5f %12.1f %12.1f"):format(r.name, r.iters, r.ms, r.api, r.bytes))
end
print("")
print("timings are for orientation only — compare scenarios within a run, never across machines")

if opts.out then
    local parts = {}
    for i, r in ipairs(rows) do
        parts[i] = ('{"scenario":"%s","iters":%d,"msPerIter":%.6f,"apiPerIter":%.1f,"bytesPerIter":%.1f}')
            :format(r.name, r.iters, r.ms, r.api, r.bytes)
    end
    local f = assert(io.open(opts.out, "w"))
    f:write('{"label":"' .. opts.label .. '","scenarios":[' .. table.concat(parts, ",") .. "]}\n")
    f:close()
end

if budgetsOver > 0 then
    io.stderr:write(("perf: %d frame-budget checks over\n"):format(budgetsOver))
    os.exit(1)
end
