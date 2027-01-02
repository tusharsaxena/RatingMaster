local addonName, NS = ...
-- modules/Diagnostics.lua — this addon's sections of `/rtm diagnostics` (debug-logging-§14). The
-- library writes the markers, the identity header, a pcall per section and the cap.
NS.Diagnostics = NS.Diagnostics or {}

local TAG = "Diag"

-- Read state, never act: no hold, no event, no timer. `out:add` formats %s only, so raw values.
local function identity(out)
    local db, LC = NS.db, NS.Lifecycle
    out:add(TAG, "schema stored=%s code=%s", db.global.schemaVersion, NS.SCHEMA_VERSION)
    out:add(TAG, "profile=%s", db:GetCurrentProfile())
    out:add(TAG, "enabled=%s stoodDown=%s", NS.GetSetting("enabled"), NS.IsStoodDown())
    out:joined(TAG, "holds", LC:Holds())
end

local function settings(out)
    -- get(row) is handed the row: read its path.
    out:nonDefaults(NS.Schema, function(row) return NS.GetSetting(row.path) end,
        function(row) return row.default end,
        function(row, value) return type(value) == "table" and NS.ShownValue(row, value) or value end, { always = { "enabled", "skin.source", "skin.skin" } })
end

local function state(out)
    if NS.IsStoodDown() then out:add(TAG, "stood down: runtime state released") return end
    out:add(TAG, "testMode=%s mayShow=%s", NS.IsTestMode(), NS.MayShow())
end

local function skin(out)
    local lib = LibStub and LibStub("LibKa0s-Skin-1.0", true)
    out:add(TAG, "skin engine=%s", lib and lib.MINOR or "absent")
    if not lib then return end
    local source, key = NS.SkinChoice()
    local appliedSource, appliedKey = lib:GetChoice(addonName)
    out:add(TAG, "stored=%s:%s applied=%s:%s", source, key, appliedSource, appliedKey)
end

local function rejected(out)
    out:list(TAG, "rejected events", NS.rejectedEvents or {})
end

-- The client and the launcher.
local function integrations(out)
    out:add(TAG, "client=%s", NS.Compat.ClientKey())
    local Lc = NS.Launcher
    out:add(TAG, "launcher: registered=%s shown=%s", Lc:IsRegistered(), Lc:IsShown())
end

-- The upgrade figure: what it was told to use, what it can use, and how much of your own there is.
local function figure(out)
    local cfg, ctx = NS.db.profile.upgrade, NS.Context.Get()
    local own = 0
    for _ in pairs(NS.StatLists.Yours(cfg.weights, ctx) or {}) do own = own + 1 end
    out:add(TAG, "upgrade figure: source=%s build=%s weights=%s", cfg.source, ctx.build, own)
    out:add(TAG, "pawn: loaded=%s ready=%s", NS.Compat.PawnLoaded(), NS.Compat.PawnReady())
end

-- The tooltip: whether its hook is on, how many blocks and lines it wrote since the login, and what it draws. The
-- game's own changes found but not hidden were not the ones the client answers.
local function tooltip(out)
    local hooked, drawn, written = NS.ItemTip.Counters()
    local cfg = NS.db.profile.summary
    out:add(TAG, "item tooltip: hooked=%s drawn=%s lines=%s", hooked, drawn, written)
    out:add(TAG, "game lines: hide=%s hooked=%s found=%s hidden=%s", NS.db.profile.compare.hideGame, NS.TipCompare.Counters())
    local colors = NS.db.profile.colors
    out:add(TAG, "stat colors: source=%s ellesmere=%s own=%s gives=%s summary=%s", colors.source, NS.Compat.EllesmereColors(),
        colors.own, colors.gives, colors.summary)
    out:add(TAG, "block: enabled=%s layout=%s show=%s detail=%s", cfg.enabled, cfg.layout, cfg.show, cfg.detail)
end

--- The sections, in report order (read at RUN time by core/DebugLogSetup.lua's descriptor).
function NS.Diagnostics.Sections()
    return {
        { "identity", identity },
        { "settings", settings },
        { "state", state },
        { "integrations", integrations },
        { "figure", figure },
        { "tooltip", tooltip },
        { "skin", skin },
        { "timing", NS.DebugLog.TimingSection },             -- how long the live preview took to open (performance-§13)
        { "rejected", rejected },
    }
end
