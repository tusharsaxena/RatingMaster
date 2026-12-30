-- tests/test_pages.lua — the settings pages: the seven of the design, in order, each one drawn.
local T = _G.RTM_TEST
local NS = T.NS
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

-- Show page `key` and answer its ctx (the library's suite seam).
local function showPage(key)
    local ctx = NS.Helpers.__panelFor(key)
    assertTrue(ctx ~= nil, "page " .. key .. " was built")
    ctx.panel:Show()
    ctx.panel:__fire("OnShow")
    return ctx
end

-- The mock's Hide fires no script, and the library lets go of the combat events on OnHide.
local function hidePage(ctx)
    ctx.panel:Hide()
    ctx.panel:__fire("OnHide")
end

test("pages: the panel lists the seven pages in the design's order", function()
    local names = {}
    for _, page in ipairs(NS.Helpers.__pages()) do names[#names + 1] = page.name end
    -- red under: a page file moved in the TOC, or a page left out of NS.FEATURE_PAGES
    assertEqual(table.concat(names, "|"), "General|Item lines|Summary|Stats|Comparison|Upgrade figure|Profiles")
end)

test("pages: a shell carries no row, so no setting sits there doing nothing", function()
    for _, page in ipairs(NS.FEATURE_PAGES) do
        assertEqual(#NS.SchemaForPage(page.key), 0, page.key)
    end
end)

test("pages: each feature page draws one tab, its sentence and the line saying it is empty", function()
    local lines, real = {}, NS.Helpers.TextRow
    NS.Helpers.TextRow = function(ctx, text, opts)
        lines[#lines + 1] = text
        return real(ctx, text, opts)
    end
    local ok, err = pcall(function()
        for _, page in ipairs(NS.FEATURE_PAGES) do
            local before = #lines
            local ctx = showPage(page.key)
            -- red under: a page registered with no renderer, or a tab with no body
            assertEqual(ctx.activeTab, "General", page.key)
            assertEqual(lines[before + 1], page.about, page.key)
            assertEqual(#lines, before + 2, page.key .. " says there is nothing to set yet")
            hidePage(ctx)
        end
    end)
    NS.Helpers.TextRow = real
    if not ok then error(err, 0) end
end)

test("pages: General draws Master controls, Window and Skin, and no Keybindings tab", function()
    local ctx = showPage("general")
    local tabs = {}
    for _, b in ipairs(ctx.__tabLayout.buttons) do
        b:__fire("OnClick")
        tabs[#tabs + 1] = ctx.activeTab
    end
    hidePage(ctx)
    assertEqual(table.concat(tabs, "|"), "Master controls|Window|Appearance")
end)
