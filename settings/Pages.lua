local _, NS = ...
-- settings/Pages.lua — the six feature pages between General and Profiles: Item lines, Stat colors, Summary, Stats,
-- Comparison and Upgrade figure. The rows are settings/PageRows.lua's, and settings/ColorRows.lua's for Stat colors.
--
-- LOAD-BEARING: after settings/General.lua and before settings/Profiles.lua, because page order is
-- registration order; after settings/PageRows.lua, settings/StatsPage.lua and settings/WeightsPage.lua, which it reads.

local H, L = NS.Helpers, NS.L
local GENERAL = L["General"]

local drawn = {}           -- page key -> { ctx, build, watched }: the page, whose build it was drawn for, what `watch` said then

-- Defaults on a page that holds something you made asks first.
local function asking(name, key, text)
    local ask = NS.Builds.Question(name, key, text, function()
        H.RestoreDefaults(key, drawn[key].ctx)
        H.RefreshPanel(drawn[key].ctx, true)         -- a build may be gone from the page's choices
    end)
    return function() ask() end
end

local function linesNote(ctx)
    H.TextRow(ctx, L["A line shows what its stat gives you in short names: HP is health, MP is mana, AP is attack power and RAP is ranged attack power. You see the stats set to Always on the Stats page, and the key for full detail adds the ones that wait for it. That key and the decimals are set under Summary > General."])
end

-- Beside Stats on item lines colored by: the steps, again.
local function ellesmereSteps(ctx, group)
    local button = H.AceGUI:Create("Button")
    button:SetText(L["How to turn EllesmereUI's off"])
    button:SetRelativeWidth(0.5)
    if ctx.__renderDisabled then button:SetDisabled(true) end
    button:SetCallback("OnClick", function() if NS.ColorWindow then NS.ColorWindow.Show(2) end end)
    H.AttachTooltip(button, L["How to turn EllesmereUI's off"],
        L["Show where EllesmereUI's own stat coloring is switched off. That is optional: Rating Master's colors replace it."])
    group:AddChild(button)
end

--- The feature pages in the order the panel lists them: the page key (its rows' `page`), its name, the Defaults
--- button's tooltip, what is drawn after a tab's rows and beside a row, its own Defaults where it asks first, and `watch`: an
--- answer that draws the page again when it is another one the next time the page is shown.
NS.FEATURE_PAGES = {
    { key = "lines", name = L["Item lines"], after = { [GENERAL] = linesNote },
      tip = L["Reset every setting on this page to its default."] },
    { key = "colors", name = L["Stat colors"], pair = { ["colors.source"] = ellesmereSteps }, watch = NS.Compat.EllesmereColors,
      tip = L["Reset every setting on this page to its default."] },
    { key = "summary", name = L["Summary"], tip = L["Reset every setting on this page to its default."] },
    { key = "stats", name = L["Stats"], after = { [GENERAL] = NS.StatsPage.Render }, before = NS.StatsPage.Cancel,
      tip = L["Go back to the automatic list for every build. Asks first."],
      defaults = asking("RATINGMASTER_STATS_DEFAULTS", "stats",
          L["Go back to the automatic list of stats for every build on this profile? Every list you changed is lost."]) },
    { key = "comparison", name = L["Comparison"], tip = L["Reset every setting on this page to its default."] },
    { key = "upgrade", name = L["Upgrade figure"],
      after = { [GENERAL] = NS.WeightsPage.Status, [NS.WEIGHTS_TAB] = NS.WeightsPage.Render },
      tip = L["Reset the source, and set every weight of every build back to 0. Asks first."],
      defaults = asking("RATINGMASTER_UPGRADE_DEFAULTS", "upgrade",
          L["Reset the Upgrade figure page? Every weight you set, for every build on this profile, is lost."]) },
}

local function builder(page)
    return function(mainCategory)
        local ctx = H.CreatePanel("RatingMaster" .. page.key .. "Panel", page.name, {
            pageKey = page.key, defaultsButton = true, defaultsTooltip = page.tip,
        })
        local mine = { ctx = ctx }
        drawn[page.key] = mine
        ctx.panel.defaultsOnClick = page.defaults or function() H.RestoreDefaults(page.key, ctx) end
        H.SetRenderer(ctx, function(c)
            if page.before then page.before() end
            H.ClearScroll(c)
            mine.build, mine.watched = NS.Context.Get().build, page.watch and page.watch()
            H.RenderTabbedSchema(c, page.key, page.after, page.pair)
        end)
        -- Your talents or specialization may have changed since it was drawn. Only the pages about a build ask.
        if page.defaults then
            ctx.panel:HookScript("OnShow", function()
                if mine.build and mine.build ~= NS.Context.Get().build then H.RefreshPanel(ctx, true) end
            end)
        end
        if page.watch then
            ctx.panel:HookScript("OnShow", function()
                if mine.build and mine.watched ~= page.watch() then H.RefreshPanel(ctx, true) end
            end)
        end
        return Settings.RegisterCanvasLayoutSubcategory(mainCategory, ctx.panel, page.name)
    end
end

for _, page in ipairs(NS.FEATURE_PAGES) do
    NS.RegisterOptionsPage(page.key, page.name, builder(page))
end

-- Whether the game's own lines can be hidden is known once the tooltip is hooked, which may be after the page was drawn.
NS.STAND_UP[#NS.STAND_UP + 1] = function()
    local page = drawn.comparison
    if page and page.build then H.RefreshPanel(page.ctx, true) end
end
