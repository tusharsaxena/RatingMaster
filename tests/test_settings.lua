-- tests/test_settings.lua — the six feature pages: what each row changes in the tooltip, the list of stats and your own
-- weights. How the pages look is for the smoke tests.
local T = _G.RTM_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local character = dofile("tests/character.lua")
local Tip = dofile("tests/mock_tooltip.lua")

local INT, STA = "ITEM_MOD_INTELLECT_SHORT", "ITEM_MOD_STAMINA_SHORT"
local CRIT = "ITEM_MOD_CRIT_RATING_SHORT"
local HEADER = "If you replace this item, the following stat changes will occur:"
local USE = "Use: Heals you for 100."
local STRINGS = dofile("tests/fixture_item_strings.lua")
local PAGES = { "lines", "colors", "summary", "stats", "comparison", "upgrade" }

-- A game with a new chest, the worn one and Blizzard's comparison manager: { ns, m, tips, tip, who, worn }.
local function open(who, client)
    who = who or {}
    who.links = who.links or { [5] = "old" }
    local g = { who = who, keys = {} }
    g.stock = { new = { [INT] = 13, [STA] = 5, [CRIT] = 14 }, old = { [INT] = 10, [STA] = 5 } }
    local stock = g.stock
    local more = who.change
    who.change = function(m)
        if more then more(m) end
        g.tips = Tip.install(m)
        for name, text in pairs(STRINGS.enUS) do m[name] = text end
        m.ITEM_DELTA_DESCRIPTION = HEADER
        m.Enum.TooltipDataLineType = { None = 0, ItemSpellTriggerOnUse = 44 }
        m.C_TooltipInfo = { GetHyperlink = function(link)
            local lines = { { type = 0, leftText = "Item" } }
            for i, line in ipairs(g.tips.lines[link] or {}) do
                lines[i + 1] = { leftText = line, type = line == USE and 44 or 0 }
            end
            return { type = 0, lines = lines }
        end }
        m.C_Item.GetItemInfo = function(link)
            if not stock[link] then return nil end
            return link, link, 3, 60, 60, "", "", 1, "INVTYPE_CHEST", 1, 1, 4, 1, 1, 0, nil
        end
        m.C_Item.GetItemStats = function(link) return stock[link] end
        for name, key in pairs({ IsShiftKeyDown = "shift", IsControlKeyDown = "ctrl", IsAltKeyDown = "alt" }) do
            m[name] = function() return g.keys[key] == true end
        end
        g.mgr = { SetItemTooltip = function() return true end }
        m.TooltipComparisonManager = g.mgr
        m.C_TooltipComparison = { GetItemComparisonDelta = function() return { "-7 Agility" } end }
        m.StaticPopup_Show = function(name, _, loss, data) g.asked = { name = name, data = data, more = loss } end
    end
    g.ns, g.m = character(client or "forever", who)
    g.tips.lines.new = { "+13 Intellect", USE }
    g.tip = g.tips.tooltip("GameTooltip")
    g.worn = g.tips.tooltip("ShoppingTooltip1")
    g.tip.shoppingTooltips = { g.worn }
    g.mgr.tooltip, g.mgr.comparisonIndex = g.tip, 1
    g.mgr.comparisonItem, g.mgr.compareInfo = { hyperlink = "new" }, { method = 0, item = { guid = "w" }, additionalItems = {} }
    return g
end

-- Everything a hover writes: the lines, what hangs on them, and the game's own lines on the worn item.
local function hover(g, how)
    how = how or {}
    g.keys = { [how.key or ""] = true }
    g.tips.show(g.tip, how.item or "new")
    local out = {}
    for _, text in ipairs(g.tips.texts(g.tip)) do out[#out + 1] = tostring(text) end
    for _, r in ipairs(g.tips.hung(g.tip)) do
        out[#out + 1] = r.to.line and table.concat({ r.kind, tostring(r.words and r.words.text or r.text), r.to.line, tostring(r.h) }, " ") or nil
    end
    if how.game then
        g.worn:ClearLines()
        for _, line in ipairs({ "Old Vest", " ", HEADER, "-7 Agility" }) do g.worn:AddLine(line) end
        g.m.__fireHooks({ target = g.mgr, name = "SetItemTooltip" }, g.mgr, true)
        for _, text in ipairs(g.tips.texts(g.worn)) do out[#out + 1] = tostring(text) end
    end
    return table.concat(out, "\n")
end

local function show(g, key)
    local ctx = g.ns.Helpers.__panelFor(key)
    assertTrue(ctx ~= nil, "page " .. key)
    ctx.panel:Show()
    ctx.panel:__fire("OnShow")
    return ctx
end

-- No talent in use today is an estimate, so one is made one.
local function withEstimate(g)
    g.ns.Talents_Forever.ROWS[1].estimate = true
    return g
end

-- EllesmereUI beside us, its Color Stats on unless `g.theirs` says off.
local function withEllesmere(g)
    g.theirs = true
    g.m.EllesmereUI = { _SimplifiedStats = { Get = function() return g.theirs end } }
    return g
end

local function pages(g)
    g.ns.CreateOptionsPanel()
    return g
end

-- ── Every row ─────────────────────────────────────────────────────────────────────────────────

-- path -> the value to choose, and the hover that shows it.
local CASES = {
    ["lines.enabled"] = { to = false },
    ["colors.own"] = { to = false },
    ["colors.gives"] = { to = false },
    ["colors.summary"] = { to = false },
    ["colors.amounts"] = { to = "game" },
    ["colors.source"] = { to = "ellesmere", ellesmere = true },
    ["summary.enabled"] = { to = false },
    ["summary.layout"] = { to = "bars" },
    ["summary.show"] = { to = "change" },
    ["summary.detail"] = { to = "ctrl", key = "ctrl" },
    ["summary.decimals"] = { to = 0 },
    ["summary.heading"] = { to = false },
    ["summary.badge"] = { to = false, weights = true },
    ["summary.hideUnchanged"] = { to = true },
    ["summary.estimates"] = { to = false, estimate = true },
    ["summary.uncounted"] = { to = false, key = "shift" },
    ["summary.worn"] = { to = true, item = "old" },
    ["compare.hideGame"] = { to = false, game = true },
    ["upgrade.source"] = { to = "off", weights = true },
    ["upgrade.useEffects"] = { to = false, weights = true, use = true },
}

test("settings_every_row_applies: each row of the six pages changes the next tooltip", function()
    local first = withEllesmere(withEstimate(open()))
    first.ns.Context.Get()
    for _, key in ipairs(PAGES) do
        for _, row in ipairs(first.ns.SchemaForPage(key)) do
            if row.type ~= "map" and row.type ~= "color" and not row.skipRender then
                local case = CASES[row.path]
                assertTrue(case ~= nil, row.path .. " has no case")
                local g = open()
                if case.weights then g.ns.db.profile.upgrade.weights = { [g.ns.Context.Get().build] = { intellect = 1 } } end
                if case.ellesmere then withEllesmere(g) end
                if case.use then g.ns.UseEffect.Average = function(items) return items[1].link == "new" and { intellect = 5 } or nil end end
                if case.estimate then      -- see withEstimate
                    g.ns.Answer.For("new").comparison.columns[1].rows.mana.estimate = true
                end
                local before = hover(g, case)
                assertTrue(g.ns.SetByPath(row.path, case.to), row.path)
                -- red under: a setting nothing reads, or one read once at login
                assertTrue(hover(g, case) ~= before, row.path .. " changes nothing:\n" .. before)
                case.seen = true
            end
        end
    end
    for path, case in pairs(CASES) do assertTrue(case.seen, path .. " has no row") end
end)

test("settings_every_row_offered: every default of the feature pages has its row", function()
    local g = withEllesmere(withEstimate(open()))
    local have = {}
    for _, key in ipairs(PAGES) do for _, row in ipairs(g.ns.SchemaForPage(key)) do have[row.path] = row end end
    for _, part in ipairs({ "summary", "stats", "lines", "compare", "upgrade", "colors" }) do
        for name in pairs(g.ns.defaults.profile[part]) do
            if name ~= "bright" and name ~= "dim" and name ~= "asked" then     -- `asked` stands on General
                assertTrue(have[part .. "." .. name] ~= nil, part .. "." .. name .. " has no row")
            end
        end
    end
    for _, stat in ipairs(g.ns.Catalog.List()) do
        assertTrue(have["colors.bright." .. stat.key] ~= nil and have["colors.dim." .. stat.key] ~= nil, stat.key .. " has no colors")
    end
end)

test("settings_choices_drawn: each choice of a dropdown is one the tooltip knows", function()
    local g = open()
    for _, path in ipairs({ "summary.layout", "summary.show", "summary.detail", "summary.decimals", "upgrade.source" }) do
        local row, found = g.ns.FindSchemaRow(path), false
        for _, choice in ipairs(row.values) do found = found or choice.value == row.default end
        assertTrue(found, path .. " offers its default")
    end
end)

test("settings_game_lines_offer: no switch where the client's changes cannot be reached", function()
    local g = open()
    local function offered()
        for _, row in ipairs(g.ns.SchemaForPage("comparison")) do if row.path == "compare.hideGame" then return true end end
        return false
    end
    assertTrue(offered())
    g.ns.TipCompare.Available = function() return false end
    assertFalse(offered())
end)

test("settings_estimates_offer: Mark estimates with ~ is there only while a number can be one", function()
    local function offered(g)
        for _, row in ipairs(g.ns.SchemaForPage("summary")) do if row.path == "summary.estimates" then return true end end
        return false
    end
    -- red under: a switch that changes nothing
    assertFalse(offered(open()))
    assertTrue(offered(withEstimate(open())))
    assertFalse(offered(withEstimate(open(nil, "retail"))), "Retail reads no talent rows")
end)

test("settings_pages_say: the pages draw with the block off, and a row that does nothing then is disabled", function()
    local g = pages(open())
    g.ns.SetByPath("summary.enabled", false)
    for _, key in ipairs(PAGES) do show(g, key) end
    local row = g.ns.FindSchemaRow("compare.hideGame")
    assertTrue(row.disabledIf(row))
    assertTrue(row.desc:find("Show the summary", 1, true) ~= nil)
    g.ns.SetByPath("summary.enabled", true)
    assertFalse(row.disabledIf(row))
end)

-- Whether each of `paths` is grayed, "yes" or "no" for one after the other.
local function grayed(g, paths)
    local out = {}
    for i, path in ipairs(paths) do
        local row = g.ns.FindSchemaRow(path)
        out[i] = row.disabledIf(row) and "yes" or "no"
    end
    return table.concat(out, " ")
end

test("settings_either_part: a row that serves item lines and the summary is grayed when both are off, not one", function()
    local g = open()
    local shared = { "summary.detail", "summary.decimals", "summary.estimates" }
    for _, case in ipairs({ { true, true, "no no no" }, { false, true, "no no no" }, { true, false, "no no no" }, { false, false, "yes yes yes" } }) do
        assertTrue(g.ns.SetByPath("summary.enabled", case[1]) and g.ns.SetByPath("lines.enabled", case[2]))
        -- red under: a bothOff that says "or"
        assertEqual(grayed(g, shared), case[3], "summary " .. tostring(case[1]) .. ", lines " .. tostring(case[2]))
    end
end)

test("settings_show_needs_table: Show is open for the table alone", function()
    local g = open()
    for layout, answer in pairs({ table = "no", bars = "yes", gain = "yes" }) do
        assertTrue(g.ns.SetByPath("summary.layout", layout))
        -- red under: a disabledIf that grays Show for "table", or that never looks at the layout
        assertEqual(grayed(g, { "summary.show" }), answer, layout)
    end
    g.ns.SetByPath("summary.layout", "table")
    g.ns.SetByPath("summary.enabled", false)
    assertEqual(grayed(g, { "summary.show" }), "yes", "nothing is drawn")
end)

test("settings_source_off_grays: without a source there is no use effect to count and no figure to show", function()
    local g = open()
    for source, answer in pairs({ auto = "no no", pawn = "no no", weights = "no no", off = "yes yes" }) do
        assertTrue(g.ns.SetByPath("upgrade.source", source))
        -- red under: a disabledIf that grays the row for every source but "off"
        assertEqual(grayed(g, { "upgrade.useEffects", "summary.badge" }), answer, source)
    end
end)

test("settings_maps_listed: the list and the weights read as words in chat", function()
    local g = open()
    g.ns.StatsPage.SetWhen(g.ns.Builds.Own(), 1, "never")
    g.m.__resetPrinted()
    g.ns.Slash:OnSlash("get stats.lists")
    g.ns.Slash:OnSlash("get upgrade.weights")
    local said = table.concat(g.m.__printed(), "\n")
    assertTrue(said:find("MAGE", 1, true) ~= nil, said)
    assertTrue(said:find("combat", 1, true) == nil, said)
    g.ns.Slash:OnSlash("set stats.lists 5")
    assertEqual(type(g.ns.db.profile.stats.lists), "table")
end)

-- ── The list of stats ─────────────────────────────────────────────────────────────────────────

local function keys(list)
    local out = {}
    for i, entry in ipairs(list) do out[i] = entry.key end
    return out
end

test("stats_edit_forks_list: an edit writes your own list whole, for that build alone", function()
    local g = pages(open({ talents = {} }))
    local S, own = g.ns.StatsPage, g.ns.Builds.Own()
    show(g, "stats")
    local before = g.ns.db.profile.stats.lists
    assertEqual(next(before), nil)
    local auto = g.ns.StatLists.For(g.ns.Context.Get())
    S.Move(own, 1, 3)
    local lists = g.ns.db.profile.stats.lists
    -- red under: an edit in place, which the tooltip cannot tell from no edit
    assertTrue(lists ~= before, "a new table")
    assertEqual(#lists[own.key], #auto, "whole")
    assertEqual(lists[own.key][3].key, auto[1].key)
    assertEqual(lists[own.key][1].key, auto[2].key)
    assertEqual(auto[1].key, g.ns.StatLists.Default(g.ns.Context.Get())[1].key, "the automatic list is as it was")
    local kept = lists[own.key]
    S.SetWhen(own, 1, "never")
    assertEqual(g.ns.db.profile.stats.lists[own.key][1].when, "never")
    assertEqual(kept[1].when, "always", "the list before is not written to")
    for key in pairs(g.ns.db.profile.stats.lists) do assertEqual(key, own.key) end
    assertEqual(table.concat(keys(g.ns.StatLists.For(g.ns.Context.Get())), " "), table.concat(keys(lists[own.key]), " "))
end)

test("stats_edit_applies: a stat set to Never leaves the next tooltip, and its row dims", function()
    local g = pages(open())
    show(g, "stats")
    assertTrue(hover(g):find("Mana", 1, true) ~= nil)
    local at
    for i, entry in ipairs(g.ns.StatLists.For(g.ns.Context.Get())) do if entry.key == "mana" then at = i end end
    local row = g.ns.StatsPage.List():RowFor(at)
    assertEqual(row.name:GetText(), "Mana")
    row.menu:__fire("OnValueChanged", "never")
    assertTrue(hover(g):find("Mana[^ ]*\n") == nil)
    assertEqual(row.menu.value, "never")
end)

test("stats_reset_follows_class: the automatic list is the build's own again, after a question", function()
    local g = pages(open({ class = "MAGE" }))
    local B, S = g.ns.Builds, g.ns.StatsPage
    local ctx = show(g, "stats")
    S.Move(B.Own(), 1, 4)
    S.AskReset(B.Own())
    assertEqual(g.asked.name, "RATINGMASTER_STATS_RESET")
    assertTrue(g.ns.db.profile.stats.lists[B.Own().key] ~= nil, "nothing before Yes")
    g.m.StaticPopupDialogs[g.asked.name].OnAccept(nil, g.asked.data)
    assertEqual(g.ns.db.profile.stats.lists[B.Own().key], nil, "no copy is left to go stale")
    local mage = g.ns.StatLists.For(g.ns.Context.Get())
    assertEqual(mage[1].when, "always")
    g.who.class = "WARRIOR"
    g.m.__fireEvent("PLAYER_TALENT_UPDATE")
    local warrior = g.ns.StatLists.For(g.ns.Context.Get())
    assertTrue(table.concat(keys(mage), " ") ~= table.concat(keys(warrior), " "))
    -- red under: a page that stays on the build it was drawn for
    ctx.panel:Hide()
    ctx.panel:__fire("OnHide")
    show(g, "stats")
    assertEqual(g.ns.StatsPage.Shown().class, "WARRIOR")
end)

test("stats_other_build: a list for another build of your class leaves yours alone", function()
    for _, client in ipairs({ "forever", "retail" }) do
        local g = pages(open({ spec = 63, primary = 4, role = "DAMAGER" }, client))
        local own, other = g.ns.Builds.Own(), nil
        for _, build in ipairs(g.ns.Builds.List({})) do if build.key ~= own.key then other = build end end
        assertTrue(other ~= nil, client .. " lists the class's other builds")
        show(g, "stats")
        g.ns.StatsPage.Show(other)
        g.ns.StatsPage.SetWhen(other, 1, "shift")
        assertEqual(g.ns.db.profile.stats.lists[own.key], nil)
        assertEqual(g.ns.db.profile.stats.lists[other.key][1].when, "shift")
        assertEqual(g.ns.StatsPage.Shown().key, other.key)
    end
end)

test("stats_defaults_ask: the Defaults of Stats and Upgrade figure ask first, and not in a fight", function()
    local g = pages(open())
    for key, popup in pairs({ stats = "RATINGMASTER_STATS_DEFAULTS", upgrade = "RATINGMASTER_UPGRADE_DEFAULTS" }) do
        local ctx = show(g, key)
        g.ns.db.profile.stats.lists = { MAGE = { { key = "mana", when = "always" } } }
        g.ns.db.profile.upgrade.weights = { MAGE = { mana = 1 } }
        g.asked, g.who.fighting = nil, true
        ctx.panel.defaultsOnClick()
        assertEqual(g.asked, nil)
        g.who.fighting = false
        ctx.panel.defaultsOnClick()
        assertEqual(g.asked.name, popup)
        g.m.StaticPopupDialogs[popup].OnAccept(nil, nil)
        assertEqual(next(key == "stats" and g.ns.db.profile.stats.lists or g.ns.db.profile.upgrade.weights), nil, key)
    end
end)

test("stats_list_drawn: every stat has a row once the build is done, a drop moves one, and a render keeps the rows", function()
    local g = pages(open())
    local ctx, S = show(g, "stats"), g.ns.StatsPage
    local want = #g.ns.StatLists.For(g.ns.Context.Get())
    S.List():Step(nil, true)
    assertEqual(S.List():Stats().laid, want)
    local first, second = S.List():RowFor(1).name:GetText(), S.List():RowFor(2).name:GetText()
    S.List().onMove(1, 2)
    assertEqual(S.List():RowFor(1).name:GetText(), second)
    assertEqual(S.List():RowFor(2).name:GetText(), first)
    g.ns.Helpers.RefreshPanel(ctx, true)
    S.List():Step(nil, true)
    -- red under: rows made again at each render
    assertEqual(S.List():Stats().built, want)
    g.ns.SetByPath("summary.detail", "alt")
    g.ns.Helpers.RefreshScalars()
    assertEqual(S.List():RowFor(1).menu.list.shift, "With Alt")
end)

test("stats_drop_in_place: a drag that changes nothing paints the list again and writes none", function()
    local g = pages(open())
    show(g, "stats")
    local list = g.ns.StatsPage.List()
    local row = list:RowFor(1)
    local name, before = row.name:GetText(), g.ns.db.profile.stats.lists
    row.name:SetText("As it was dropped")
    list.onMove(1, 1)
    -- red under: an onMove that does not paint when StatsPage.Move answers false
    assertEqual(list:RowFor(1).name:GetText(), name)
    assertTrue(g.ns.db.profile.stats.lists == before, "nothing is written")
end)

-- The page's one dropdown of builds, by its label.
local function buildBox(ctx, label)
    local found
    local function look(w)
        if w.type == "Dropdown" and w.labelText == label then found = w end
        for _, child in ipairs(w.children or {}) do look(child) end
    end
    look(ctx.scroll)
    assertTrue(found ~= nil, label .. " is drawn")
    return found
end

test("builds_gone_leave_page: a reset or a clear of the class-only build goes back to your own", function()
    local cases = {
        { page = "stats", label = "Stats for", button = function(g, class) g.ns.StatsPage.AskReset(class) end },
        { page = "upgrade", label = "Weights for", button = function(g)
            local function look(w)
                if w.type == "Button" and tostring(w.text):find("Clear these weights", 1, true) then w:__fire("OnClick") end
                for _, child in ipairs(w.children or {}) do look(child) end
            end
            look(g.ctx.scroll)
        end },
        { page = "stats", label = "Stats for", button = function(g) g.ctx.panel.defaultsOnClick() end },
        { page = "upgrade", label = "Weights for", button = function(g) g.ctx.panel.defaultsOnClick() end },
    }
    for i, case in ipairs(cases) do
        local g = pages(open({ talents = { [11232] = 5 } }))
        -- What was kept before the first talent point, under the class alone.
        g.ns.db.profile.stats.lists = { MAGE = { { key = "mana", when = "always" } } }
        g.ns.db.profile.upgrade.weights = { MAGE = { mana = 1 } }
        g.ns.Compat.TalentTree = function() return 2 end
        g.ns.Context.Invalidate()
        local own = g.ns.Builds.Own()
        assertEqual(own.key, "MAGE:2")
        g.ctx = show(g, case.page)
        if case.page == "upgrade" then for _, b in ipairs(g.ctx.__tabLayout.buttons) do b:__fire("OnClick") end end
        local box = buildBox(g.ctx, case.label)
        box:__fire("OnValueChanged", "MAGE")
        box = buildBox(g.ctx, case.label)
        assertEqual(box.value, "MAGE")
        case.button(g, { key = "MAGE", name = "Mage", ctx = { build = "MAGE", class = "MAGE", formulas = g.ns.Formulas_Forever } })
        g.m.StaticPopupDialogs[g.asked.name].OnAccept(nil, g.asked.data)
        box = buildBox(g.ctx, case.label)
        -- red under: a refresh of the values alone, which leaves the page on a build its dropdown does not have
        assertEqual(box.value, own.key, "case " .. i)
        assertTrue(box.list[box.value] ~= nil)
        if case.page == "stats" then assertEqual(g.ns.StatsPage.Shown().key, own.key) end
    end
end)

-- What was set before the first talent point, and then points in the second tree.
local function grown(client)
    local g = pages(open({ class = "MAGE", talents = { [11232] = 5 } }, client))
    g.ns.db.profile.stats.lists = { MAGE = { { key = "armor", when = "always" } } }
    g.ns.db.profile.upgrade.weights = { MAGE = { intellect = 1 } }
    g.ns.Compat.TalentTree = function() return 2 end
    g.ns.Context.Invalidate()
    return g, g.ns.Builds.Own()
end

test("carry_over: a list and weights from before the first talent point serve the tree, until it has its own", function()
    local g, own = grown("forever")
    local S, W, lists = g.ns.StatsPage, g.ns.WeightsPage, g.ns.StatLists
    assertEqual(own.key, "MAGE:2")
    -- red under: the automatic list and no weights as soon as a tree leads
    assertEqual(lists.For(g.ns.Context.Get())[1].key, "armor")
    assertEqual(W.Get(own, "intellect"), 1)
    assertTrue(hover(g):find("Upgrade", 1, true) ~= nil, hover(g))
    S.SetWhen(own, 1, "shift")
    W.Set(own, "health", 2)
    local profile = g.ns.db.profile
    assertEqual(profile.stats.lists["MAGE:2"][1].when, "shift", "an edit is the tree's own")
    assertEqual(profile.stats.lists.MAGE[1].when, "always")
    assertEqual(W.Get(own, "intellect") + W.Get(own, "health"), 3, "the first edit starts from what was there")
    assertEqual(profile.upgrade.weights.MAGE.health, nil)
end)

test("carry_over_undone: back to the automatic list and no weights are kept, though the class alone has some", function()
    local g, own = grown("forever")
    local W, lists, ctx = g.ns.WeightsPage, g.ns.StatLists, g.ns.Context.Get()
    show(g, "stats")
    local mage
    for _, one in ipairs(g.ns.Builds.List(g.ns.db.profile.stats.lists)) do if one.key == "MAGE" then mage = one end end
    g.ns.StatsPage.AskReset(mage)
    assertTrue(g.asked.more:find("every talent tree", 1, true) ~= nil, "the class's own serves the trees too")
    g.ns.StatsPage.AskReset(own)
    assertTrue(g.asked.more:find("That stays", 1, true) ~= nil, "nothing of the tree's own is lost")
    g.m.StaticPopupDialogs[g.asked.name].OnAccept(nil, g.asked.data)
    -- red under: the tree's entry taken out, so that the class's comes through again
    assertEqual(table.concat(keys(lists.For(ctx)), " "), table.concat(keys(lists.Default(ctx)), " "))
    W.Set(own, "intellect", 0)
    assertEqual(W.Get(own, "intellect"), 0)
    assertTrue(hover(g):find("Upgrade", 1, true) == nil)
    W.Set(own, "intellect", 3)
    assertEqual(W.Get(own, "intellect"), 3)
end)

test("carry_over_forever_only: on Retail every build has its own", function()
    local ns = pages(open({ spec = 63, primary = 4 }, "retail")).ns
    ns.db.profile.stats.lists = { MAGE = { { key = "armor", when = "always" } } }
    assertTrue(ns.StatLists.For(ns.Context.Get())[1].key ~= "armor")
end)

-- ── Your own weights ──────────────────────────────────────────────────────────────────────────

test("weights_written_whole: a weight goes into a new table and moves the figure", function()
    local g = open()
    local W, own = g.ns.WeightsPage, g.ns.Builds.Own()
    local before = g.ns.db.profile.upgrade.weights
    assertTrue(hover(g):find("Upgrade", 1, true) == nil)
    W.Set(own, "intellect", 2)
    assertTrue(g.ns.db.profile.upgrade.weights ~= before)
    assertEqual(W.Get(own, "intellect"), 2)
    assertTrue(hover(g):find("Upgrade", 1, true) ~= nil, hover(g))
    W.Set(own, "intellect", 0)
    assertEqual(next(g.ns.db.profile.upgrade.weights), nil, "a build with no weight left is gone")
end)

test("weights_import: a Pawn string fills the build shown, and the chat says what was left out", function()
    local g = open()
    local own = g.ns.Builds.Own()
    g.m.__resetPrinted()
    assertTrue(g.ns.WeightsPage.Import(own, '( Pawn: v1: "Mine": Intellect=1, Stamina=0.5, MetaSocketEffect=9 )'))
    assertEqual(g.ns.WeightsPage.Get(own, "stamina"), 0.5)
    local said = table.concat(g.m.__printed(), "\n")
    assertTrue(said:find("Mine", 1, true) and said:find("MetaSocketEffect", 1, true), said)
    assertFalse(g.ns.WeightsPage.Import(own, "hello"))
    assertEqual(g.ns.WeightsPage.Get(own, "stamina"), 0.5, "a string that is none changes nothing")
end)

test("weights_idle_attribute: on Retail a main attribute that is not yours is not kept from a Pawn string", function()
    local g = open({ class = "HUNTER", spec = 253, primary = 2 }, "retail")
    local W, own = g.ns.WeightsPage, g.ns.Builds.Own()
    g.m.__resetPrinted()
    assertTrue(W.Import(own, '( Pawn: v1: "x": Agility=1, Strength=3 )'))
    -- red under: a Strength slider that moves nothing
    assertEqual(W.Get(own, "strength"), 0)
    assertEqual(W.Get(own, "agility"), 1)
    for _, section in ipairs(W.Sections(own)) do
        for _, one in ipairs(section.keys) do assertTrue(one.key ~= "strength") end
    end
    assertTrue(table.concat(g.m.__printed(), "\n"):find("Strength", 1, true) ~= nil)
    assertFalse(W.Import(own, '( Pawn: v1: "x": Strength=3 )'))
    assertEqual(W.Get(own, "agility"), 1, "nothing changed")
end)

test("weights_offered: what your class can use, and anything already weighed", function()
    for _, client in ipairs({ "forever", "retail" }) do
        local g = open({ spec = 63, primary = 4 }, client)
        local own = g.ns.Builds.Own()
        local function shown(key)
            for _, section in ipairs(g.ns.WeightsPage.Sections(own)) do
                for _, one in ipairs(section.keys) do if one.key == key then return true end end
            end
            return false
        end
        assertTrue(shown("intellect"), client)
        assertFalse(shown("parry"), client)
        g.ns.WeightsPage.Set(own, "parry", 1)
        assertTrue(shown("parry"), client)
        for _, section in ipairs(g.ns.WeightsPage.Sections(own)) do assertTrue(#section.keys > 0, section.label) end
    end
end)

test("weights_page: both tabs draw, and the sliders are off while Pawn or nothing gives the figure", function()
    local g = pages(open())
    local ctx = show(g, "upgrade")
    for _, b in ipairs(ctx.__tabLayout.buttons) do b:__fire("OnClick") end
    assertEqual(ctx.activeTab, g.ns.L["My weights"])
    assertFalse(g.ns.WeightsPage.Idle())
    local slider
    local function look(w)
        if w.type == "Slider" and w.labelText == "Intellect" then slider = w end
        for _, child in ipairs(w.children or {}) do look(child) end
    end
    look(ctx.scroll)
    slider:__fire("OnMouseUp", 1.5)
    assertEqual(g.ns.WeightsPage.Get(g.ns.Builds.Own(), "intellect"), 1.5)
    slider:__fire("OnMouseUp", 0)
    -- red under: the rounding of a step kept as a weight, so the build never has none
    assertEqual(next(g.ns.db.profile.upgrade.weights), nil)
    for _, source in ipairs({ "pawn", "off" }) do
        g.ns.SetByPath("upgrade.source", source)
        assertTrue(g.ns.WeightsPage.Idle(), source)
    end
end)

test("settings: the fonts and the skin picker's faces are loaded in the idle slot after login", function()
    local _, _, m = T.enableAddon()
    local S = m.LibStub("LibKa0s-Stepper-1.0")
    -- red under: a descriptor without `fontPreload = "idle"` or `skinPickerWarm = "idle"` (performance-§13)
    assertEqual(S.IdleState("LibKa0s-Options.fonts"), "queued")
    assertEqual(S.IdleState("LibKa0s-Options.skinPicker"), "queued")
end)

-- ── Stat colors ───────────────────────────────────────────────────────────────────────────────

-- The colors page drawn on `g`: what AceGUI was asked for, { { kind, label, r, g, b, disabled, click }, ... }.
local function colorsPage(g)
    local made = {}
    local create = g.ns.Helpers.AceGUI.Create
    g.ns.Helpers.AceGUI.Create = function(self, kind, ...)
        local widget = create(self, kind, ...)
        local one = { kind = kind, widget = widget, parents = #made }
        made[#made + 1] = one
        for _, call in ipairs({ "SetLabel", "SetText" }) do
            local real = widget[call]
            if real then widget[call] = function(w, text, ...) one.label = one.label or text return real(w, text, ...) end end
        end
        return widget
    end
    g.made = made
    g.page = show(g, "colors")
    return g
end

local function labels(g, kind)
    local out = {}
    for _, one in ipairs(g.made) do if one.kind == kind then out[#out + 1] = one.label end end
    return out
end
local function among(list, want)
    for _, one in ipairs(list) do if one == want then return true end end
    return false
end

test("colors_page_rows: every stat of this client has its two colors side by side, and no other's", function()
    for client, case in pairs({ forever = { has = "Spirit", hasNot = "Mastery" }, retail = { has = "Mastery", hasNot = "Spirit" } }) do
        local g = colorsPage(pages(open(nil, client)))
        local pickers = labels(g, "ColorPicker")
        assertEqual(#pickers, 2 * #g.ns.Catalog.List(), client)
        -- red under: an odd row among them, which puts a stat's softer color beside the next stat
        for i = 1, #pickers, 2 do assertEqual(pickers[i + 1], pickers[i] .. ", softer", client) end
        assertTrue(among(pickers, case.has), case.has)
        assertFalse(among(pickers, case.hasNot), case.hasNot)
    end
end)

test("colors_source_offer: Colored by and its button are there only while EllesmereUI colors, and follow it", function()
    local CHOICE, HOW = "Stats on item lines colored by", "How to turn EllesmereUI's off"
    local g = withEllesmere(pages(open()))
    g.theirs = false
    colorsPage(g)
    assertFalse(among(labels(g, "Dropdown"), CHOICE))
    assertFalse(among(labels(g, "Button"), HOW))
    local function again()
        g.page.panel:Hide()
        g.page.panel:__fire("OnHide")
        for i = #g.made, 1, -1 do g.made[i] = nil end
        g.page.panel:Show()
        g.page.panel:__fire("OnShow")
    end
    g.theirs = true
    again()
    -- red under: a page that keeps what it drew the first time
    assertTrue(among(labels(g, "Dropdown"), CHOICE))
    assertTrue(among(labels(g, "Button"), HOW))
    g.ns.SetByPath("colors.source", "ellesmere")
    g.theirs = false
    again()
    assertFalse(among(labels(g, "Dropdown"), CHOICE))
    assertEqual(g.ns.db.profile.colors.source, "ellesmere", "kept while it is not offered")
end)

test("colors_grayed: a row that would do nothing is grayed", function()
    local g = withEllesmere(open())
    local paths = { "colors.gives", "colors.summary", "colors.amounts", "colors.source" }
    assertEqual(grayed(g, paths), "no no no no")
    g.ns.SetByPath("colors.source", "ellesmere")
    assertEqual(grayed(g, paths), "no no yes no", "EllesmereUI's amounts are its own")
    g.ns.SetByPath("summary.enabled", false)
    assertEqual(grayed(g, paths), "no yes yes no")
    g.ns.SetByPath("lines.enabled", false)
    assertEqual(grayed(g, paths), "yes yes yes no")
    g.ns.SetByPath("colors.own", false)
    assertEqual(grayed(g, paths), "yes yes yes yes")
end)

test("colors_defaults: the page's Defaults brings every color and switch back, and a bright color leaves its dim one", function()
    local g = colorsPage(pages(open()))
    local colors = g.ns.db.profile.colors
    local dim = g.ns.StatColors.Code("mana", false)
    g.ns.SetByPath("colors.bright.mana", { 1, 0, 0, 1 })
    g.ns.SetByPath("colors.own", false)
    assertEqual(g.ns.StatColors.Code("mana", false), dim)
    assertEqual(g.ns.StatColors.Code("mana", true), "|cffff0000")
    g.page.panel.defaultsOnClick()
    assertEqual(g.ns.StatColors.Code("mana", true), "|cff4fc3f7")
    assertTrue(colors.own)
end)
