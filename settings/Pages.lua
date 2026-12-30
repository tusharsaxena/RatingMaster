local _, NS = ...
-- settings/Pages.lua — the five feature pages between General and Profiles: Item lines, Summary,
-- Stats, Comparison and Upgrade figure. Each is a shell: one tab saying what the page will hold, with
-- no setting that does nothing.
--
-- LOAD-BEARING: after settings/General.lua and before settings/Profiles.lua, because page order is
-- registration order.
local H = NS.Helpers
local L = NS.L

--- The feature pages in the order the panel lists them: the page key (its rows' `page`), its name and
--- the sentence its one tab shows.
NS.FEATURE_PAGES = {
    { key = "lines",      name = L["Item lines"],
      about = L["Text after a stat on the item's own lines."] },
    { key = "summary",    name = L["Summary"],
      about = L["The block at the bottom of an item tooltip."] },
    { key = "stats",      name = L["Stats"],
      about = L["Which stats appear, in which order, and when."] },
    { key = "comparison", name = L["Comparison"],
      about = L["What an item is compared against."] },
    { key = "upgrade",    name = L["Upgrade figure"],
      about = L["The figure that says how much better or worse an item is."] },
}

local function renderShell(page)
    return function(ctx)
        H.TextRow(ctx, page.about)
        H.TextRow(ctx, L["There is nothing to set here in this version yet."])
    end
end

local function builder(page)
    local tabs = { tabs = { { key = "General", label = L["General"], render = renderShell(page) } } }
    return function(mainCategory)
        local ctx = H.CreatePanel("RatingMaster" .. page.key .. "Panel", page.name, {
            pageKey = page.key, defaultsButton = false,
        })
        H.SetRenderer(ctx, function(c)
            H.ClearScroll(c)
            H.RenderTabbedSchema(c, page.key, nil, nil, tabs)
        end)
        return Settings.RegisterCanvasLayoutSubcategory(mainCategory, ctx.panel, page.name)
    end
end

for _, page in ipairs(NS.FEATURE_PAGES) do
    NS.RegisterOptionsPage(page.key, page.name, builder(page))
end
