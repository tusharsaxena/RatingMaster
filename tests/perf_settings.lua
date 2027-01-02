-- tests/perf_settings.lua — the settings scenarios of tests/perf.lua: the pages whose bodies this addon draws itself, the
-- list of Stats and the weights of Upgrade figure. The other pages are rows the library draws. Not a suite.
--
--   dofile("tests/perf_settings.lua")(B, PB, newAddon, ceilings)
--     newAddon(change) -> ns, mock    a fresh addon, enabled, `change` run on its mock before any file loads
--
--   statsOpen, statsRows      Stats drawn for the first time, with the first rows of its list; then the other rows, a few
--                             a frame
--   statsRedraw               the page drawn again, as another build in Stats for does
--   upgradeOpen               Upgrade figure drawn for the first time, on its General tab
--   weightsTab, weightsRedraw the click onto My weights, back and forth, and that tab drawn again
--
-- THE CHARACTER is a mage with a weight for every stat that takes one, so every slider there can be is drawn: the most the
-- tab holds. `widgets` counts the AceGUI widgets asked for, recycled ones too.

local REDRAWS = 10

local function open(PB, newAddon)
    local client = os.getenv("KA0S_KIT_CLIENT") == "forever" and "forever" or "retail"
    local who = client == "retail" and { spec = 63, primary = 4, role = "DAMAGER" } or {}
    _G.RTM_TEST = { enableAddon = function(opts) return newAddon(opts.mock) end }
    local ns, m = dofile("tests/character.lua")(client, who)
    _G.RTM_TEST = nil
    ns.addon:CancelAllTimers()
    m.C_Timer.After = function() end                                        -- the double queues every call of the library's
    m.debugprofilestop = function() return os.clock() * 1000 end            -- the list ends its step by it
    local weights = {}
    for _, one in ipairs(ns.Score.Keys()) do weights[one.key] = 1 end
    ns.db.profile.upgrade.weights = { [ns.Context.Get().build] = weights }
    return ns, PB.countCalls(m)
end

-- The page `key` as the settings window shows it.
local function show(ns, key)
    local ctx = ns.Helpers.__panelFor(key)
    ctx.panel:Show()
    ctx.panel:__fire("OnShow")
    return ctx
end

local function tab(ctx, at) ctx.__tabLayout.buttons[at]:__fire("OnClick") end

return function(B, PB, newAddon, ceilings)
    local ns, api = open(PB, newAddon)
    local H, ctx = ns.Helpers, nil
    local widgets, create = 0, H.AceGUI.Create
    H.AceGUI.Create = function(...)
        widgets = widgets + 1
        return create(...)
    end
    local counters = { api = api.count, widgets = function() return widgets end }
    local function run(kind, name, fn, iters)
        B[kind](B, name, fn, { iters = iters, counters = counters, ceilings = ceilings[name] })
    end

    run("open", "statsOpen", function() ctx = show(ns, "stats") end)
    local list = ns.StatsPage.List()
    run("stepped", "statsRows", function(budget) return list:Step(budget) end)
    local last = #ns.StatLists.For(ns.StatsPage.Shown().ctx)
    if not list:RowFor(last) then error("the list of Stats is not all there: " .. last) end
    run("transition", "statsRedraw", function() H.RefreshPanel(ctx, true) end, REDRAWS)
    ctx.panel:Hide()
    ctx.panel:__fire("OnHide")

    run("open", "upgradeOpen", function() ctx = show(ns, "upgrade") end)
    local at, before = 1, widgets
    run("transition", "weightsTab", function()
        at = 3 - at
        tab(ctx, at)
    end, 2 * REDRAWS)
    if ctx.activeTab ~= "My weights" then tab(ctx, 2) end
    if widgets - before < #ns.Score.Keys() then error("My weights drew fewer widgets than there are weights") end
    run("transition", "weightsRedraw", function() H.RefreshPanel(ctx, true) end, REDRAWS)
    ctx.panel:Hide()
    ctx.panel:__fire("OnHide")

    run("open", "colorsOpen", function() ctx = show(ns, "colors") end)
    run("transition", "colorsRedraw", function() H.RefreshPanel(ctx, true) end, REDRAWS)
end
