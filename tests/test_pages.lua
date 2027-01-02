-- tests/test_pages.lua — the settings pages: the seven of the design and Stat colors, in order, each one drawn.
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

test("pages: the panel lists the eight pages in order", function()
    local names = {}
    for _, page in ipairs(NS.Helpers.__pages()) do names[#names + 1] = page.name end
    -- red under: a page file moved in the TOC, or a page left out of NS.FEATURE_PAGES
    assertEqual(table.concat(names, "|"), "General|Item lines|Stat colors|Summary|Stats|Comparison|Upgrade figure|Profiles")
end)

test("pages: each feature page draws its tabs, every row in one of them", function()
    local want = { upgrade = "General|My weights" }
    for _, page in ipairs(NS.FEATURE_PAGES) do
        local ctx, tabs, groups = showPage(page.key), {}, {}
        for _, b in ipairs(ctx.__tabLayout.buttons) do
            b:__fire("OnClick")
            tabs[#tabs + 1], groups[ctx.activeTab] = ctx.activeTab, true
        end
        hidePage(ctx)
        -- red under: a group no tab is keyed by, or a page registered with no renderer
        assertEqual(table.concat(tabs, "|"), want[page.key] or "General", page.key)
        assertTrue(#NS.SchemaForPage(page.key) > 0, page.key .. " has rows")
        for _, row in ipairs(NS.SchemaForPage(page.key)) do assertTrue(groups[row.group], row.path) end
    end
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
