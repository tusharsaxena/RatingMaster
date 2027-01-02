-- tests/test_preview.lua — the live preview beside the settings (modules/Preview.lua) and its made-up items
-- (modules/SampleItems.lua): when it is there, what it follows, and that no sample is handed to the client. How it looks
-- is for the smoke tests.
local T = _G.RTM_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local character = dofile("tests/character.lua")
local Tip = dofile("tests/mock_tooltip.lua")

local CLIENTS = { "forever", "retail" }
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }

-- A game with its item tooltips: { ns, m, tips, who }.
local function open(who, client)
    who = who or {}
    local g = { who = who }
    local more = who.change
    who.change = function(m)
        g.tips = Tip.install(m)
        if more then more(m) end
    end
    g.ns, g.m = character(client or "forever", who)
    return g
end

local function panel(g) return g.ns.Preview.Frame() end
local function tip(g) return panel(g).tip end
local function shown(g)
    local f = panel(g)
    return f ~= nil and f:IsShown() and g.m.SettingsPanel:IsShown()
end

local function bare(text) return (tostring(text):gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

-- Everything the preview shows a frame later, its hung words included: a drawing can be put off that long, and the block's
-- library takes down then what the last fill no longer uses.
local function text(g)
    g.m.__fireTimers()
    local out = {}
    for _, line in ipairs(g.tips.texts(tip(g))) do out[#out + 1] = bare(line) end
    for _, r in ipairs(g.tips.hung(tip(g))) do local said = r.words and r.words.text or r.text out[#out + 1] = said and bare(said) or tostring(r.w) end
    return table.concat(out, "\n")
end
local function has(g, words) return text(g):find(words, 1, true) ~= nil end

local function start(g)
    g.ns.ToggleTestMode()
    return g
end

-- The player closes the settings window: its children go off the screen with it, their own shown flags kept.
local function closeSettings(g)
    g.m.SettingsPanel:Hide()
    panel(g):__fire("OnHide")
end

-- ── Where and when ────────────────────────────────────────────────────────────────────────────

test("preview: test mode opens the settings with the preview beside them", function()
    local g = start(open())
    assertTrue(shown(g), "the settings and the preview are on screen")
    assertEqual(panel(g):GetParent(), g.m.SettingsPanel, "it hides and moves with the settings window")
    assertTrue(has(g, "Rating Master"), text(g))
end)

test("preview_closes_with_settings: closing the settings ends test mode, hiding the interface does not", function()
    local g = start(open())
    local before = text(g)
    tip(g):ClearLines()
    panel(g):__fire("OnHide")                                   -- Alt-Z: off the screen, the settings still open
    assertTrue(g.ns.IsTestMode(), "a hidden interface is not a close")
    panel(g):__fire("OnShow")
    assertEqual(text(g), before, "and the tooltip is filled again when it is back")
    closeSettings(g)
    -- red under: a preview that stays on alone, or a test mode left on with nothing to show
    assertFalse(g.ns.IsTestMode(), "test mode ended")
    assertFalse(panel(g):IsShown(), "and the preview does not come back with the next open")
end)

test("preview: turning test mode off takes the preview down and leaves the settings open", function()
    local g = start(open())
    g.ns.ToggleTestMode()
    assertFalse(panel(g):IsShown())
    assertTrue(g.m.SettingsPanel:IsShown(), "the settings stay")
    start(g)
    panel(g).closeButton:GetScript("OnClick")(panel(g).closeButton, "LeftButton")
    assertFalse(g.ns.IsTestMode(), "its close mark ends test mode too")
end)

test("preview_refused_in_combat: it does not start in a fight, and a fight ends it", function()
    local g = open()
    g.who.fighting = true
    g.ns.ToggleTestMode()
    assertFalse(g.ns.IsTestMode())
    assertFalse(g.m.SettingsPanel:IsShown(), "nothing was opened")
    g.who.fighting = false
    start(g)
    assertTrue(shown(g))
    g.who.fighting = true
    g.ns.addon:OnEnterCombat()
    -- red under: a preview that does not listen for the end of test mode
    assertFalse(panel(g):IsShown(), "combat took it down")
end)

test("preview: it stays on a page of ours that is open, and says so when the settings cannot open", function()
    local g = open()
    local opened, real = {}, g.ns.OpenOptionsPanel
    g.ns.OpenOptionsPanel = function(key) opened[#opened + 1] = key or "main" return real(key) end
    start(g)
    assertEqual(table.concat(opened, ","), "summary", "the page with most to try out")
    g.ns.ToggleTestMode()
    local ctx = g.ns.Helpers.CreatePanel("RatingMasterProbePanel", "Probe", {})
    ctx.panel:Show()
    start(g)
    assertEqual(#opened, 1, "the page you were on stays")
    g.ns.ToggleTestMode()
    ctx.panel:Hide()
    g.ns.OpenOptionsPanel = function() return nil end
    g.m.__resetPrinted()
    g.ns.Slash:OnSlash("test")
    assertFalse(g.ns.IsTestMode(), "no test mode without its preview")
    assertEqual(#g.m.__printed(), 1, table.concat(g.m.__printed(), "\n"))
end)

test("preview: the test strip says so under the title bar, and ends the mode", function()
    local g = start(open())
    local strip = panel(g).strip
    assertTrue(strip:IsShown() and strip.kind == "test", "the marker is on")
    assertTrue(#strip.text:GetText() > 0, "it reads without a hover")
end)

test("preview: a companion window has a close mark and no other", function()
    local g = start(open())
    assertTrue(panel(g).headerButtons.companion == true and panel(g).headerButtons.settings == nil)
end)

test("preview: it docks at the right, and at the left where the right has no room", function()
    local g = start(open())
    local f, room = panel(g), { left = 400, right = 400 }
    local at = {}
    f.SetPoint = function(_, point, to, relPoint) at.point, at.to, at.relPoint = point, to, relPoint end
    g.ns.Compat.RoomBeside = function() return room.left, room.right end
    local function again() g.ns.ToggleTestMode() g.ns.ToggleTestMode() return at.relPoint end
    assertEqual(again(), "TOPRIGHT")
    assertEqual(at.to, g.m.SettingsPanel)
    room.right = 40
    assertEqual(again(), "TOPLEFT")
    room.left = nil                                              -- the client would not say
    room.right = nil
    assertEqual(again(), "TOPRIGHT")
end)

test("preview: the skin picker's opening leaves test mode and the settings alone, its eye starts it", function()
    local g = open()
    local spec = g.ns.SkinPickerSpec().preview
    -- red under: an isShown that answers the mode, which makes the library start the preview at the first login
    assertTrue(spec.isShown(), "nothing of ours has to be opened for the picker")
    g.ns.db.profile.skin.pickerSeen = false
    assertTrue(g.ns.MaybeShowSkinPicker() ~= nil, "the first-run picker is up")
    assertFalse(g.ns.IsTestMode() or g.m.SettingsPanel:IsShown(), "and nothing else")
    spec.enter("eye")
    assertTrue(shown(g), "the eye opens the preview")
    spec.exit("eye")
    assertFalse(g.ns.IsTestMode())
end)

-- ── What it follows ───────────────────────────────────────────────────────────────────────────

test("preview_follows_setting: a changed option shows at once, on every row that writes to the tooltip", function()
    local g = start(open())
    g.ns.Preview.Show("chest", true)
    for _, case in ipairs({
        { "summary.layout", "bars" }, { "summary.layout", "gain" }, { "summary.layout", "table" }, { "summary.show", "change" },
        { "summary.decimals", 0 }, { "summary.heading", false }, { "summary.badge", false }, { "summary.uncounted", false },
        { "lines.enabled", false }, { "lines.enabled", true }, { "summary.enabled", false }, { "summary.enabled", true },
    }) do
        local before = text(g)
        assertTrue(g.ns.SetByPath(case[1], case[2]), case[1])
        -- red under: a preview drawn once, or only when it is opened
        assertTrue(text(g) ~= before, case[1] .. " = " .. tostring(case[2]) .. " changed nothing:\n" .. before)
    end
end)

test("preview: it follows your list of stats, your weights, a reset and another profile", function()
    local g = start(open())
    local ns, build = g.ns, g.ns.Context.Get().build
    assertTrue(has(g, "Mana"), text(g))
    local list = ns.StatLists.For(ns.Context.Get())
    for _, entry in ipairs(list) do if entry.key == "mana" then entry.when = "never" end end
    ns.SetByPath("stats.lists", { [build] = list })
    assertFalse(has(g, "\nMana"), text(g))
    ns.ApplyDefault(ns.FindSchemaRow("stats.lists"))
    assertTrue(has(g, "\nMana"), "a reset")
    local example = text(g)
    ns.SetByPath("upgrade.weights", { [build] = { stamina = 1 } })
    assertTrue(text(g) ~= example, "your own weights take over from the example's")
    assertTrue(has(g, "Downgrade"), "the worn chest has more Stamina: " .. text(g))
    ns.db:ResetProfile()
    assertEqual(text(g), example)
end)

test("preview: several settings changed at once draw it once", function()
    local g = start(open())
    local real, drawn = g.ns.SampleItems.Answer, 0
    g.ns.SampleItems.Answer = function(...) drawn = drawn + 1 return real(...) end
    g.ns.Helpers.RestoreDefaults("summary")
    g.m.__fireTimers()
    -- red under: a drawing for each of the page's rows
    assertEqual(drawn, 1)
end)

test("preview: the view buttons are Normal and your key, and go when full detail is all there is", function()
    local g = start(open())
    local f = panel(g)
    assertEqual(f.views.full.label:GetText(), "With Shift")
    g.ns.SetByPath("summary.detail", "ctrl")
    assertEqual(f.views.full.label:GetText(), "With Ctrl")
    assertFalse(has(g, "Not counted"))
    f.views.full:GetScript("OnClick")(f.views.full)
    assertTrue(has(g, "Not counted"), text(g))
    g.ns.SetByPath("summary.detail", "always")
    assertFalse(f.views.full:IsShown() or f.views.plain:IsShown())
    assertTrue(has(g, "Not counted"), text(g))
end)

test("preview: a new specialization or level redraws it", function()
    local g = start(open())
    local before = text(g)
    g.who.class = "WARRIOR"
    g.ns.Context.Get().class = "WARRIOR"
    g.ns.addon:OnPreviewCharacter()
    assertTrue(text(g) ~= before, text(g))
end)

test("preview_follows_values: your new numbers redraw it a frame after the game says them, once", function()
    for _, event in ipairs({ "UNIT_STATS", "COMBAT_RATING_UPDATE", "MASTERY_UPDATE" }) do
        local g = start(open())
        local before = text(g)
        g.m.__fireEvent("PLAYER_LEVEL_CHANGED")                  -- comes before the new numbers do
        assertEqual(text(g), before)
        g.m.UnitHPPerStamina = function() return 25 end
        local real, drawn = g.ns.SampleItems.Answer, 0
        g.ns.SampleItems.Answer = function(...) drawn = drawn + 1 return real(...) end
        g.m.__fireEvent("UNIT_STATS", "party1")
        g.m.__fireTimers()
        assertEqual(drawn, 0, "somebody else's")
        g.m.__fireEvent(event, "player")
        g.m.__fireEvent(event, "player")
        -- red under: a preview that is drawn on the talent and level events alone
        assertTrue(text(g) ~= before, event .. " left the old numbers:\n" .. before)
        assertEqual(drawn, 1, event)
        g.ns.ToggleTestMode()
        g.m.__fireEvent(event, "player")
        g.m.__fireTimers()
        assertEqual(drawn, 1, "nothing is drawn with test mode off")
    end
end)

-- ── The samples ───────────────────────────────────────────────────────────────────────────────

-- key -> what the tooltip has to say, and in full detail.
local STATES = {
    chest = { "vs. Equipped  Worn chest", "Upgrade ", "You would lose: " },
    ring = { "Best swap  First worn ring", "Ring 2", "Ring 1", "You lose on use (Ring 2), 17% of the time: " },
    twoHand = { "vs. Equipped  Worn weapon, Worn off hand", "Downgrade ", "damage per second" },
    trinket = { "vs. Equipped  Empty slot", "Empty slot", "Use: ", "On use, 17% of the time: " },
    cloak = { "vs. Equipped  Worn cloak", "No change", "Cloak" },
    worn = { "You are wearing this", "Rating Master", "Set: " },
}

test("preview_samples_show_every_state: up, down, the same, two rings, an empty slot, worn, for every class", function()
    for _, client in ipairs(CLIENTS) do
        for _, class in ipairs(CLASSES) do
            local g = start(open({ class = class }, client))
            g.ns.SetByPath("summary.worn", true)
            local seen = 0
            for _, sample in ipairs(g.ns.SampleItems.List()) do
                g.ns.Preview.Show(sample.key, true)
                seen = seen + 1
                for _, words in ipairs(STATES[sample.key]) do
                    assertTrue(has(g, words), table.concat({ client, class, sample.key, words }, " ") .. "\n" .. text(g))
                end
                assertFalse(has(g, "None of the stats you show"), client .. " " .. class .. " " .. sample.key)
            end
            assertEqual(seen, 6)
        end
    end
end)

test("preview: the badge's figure is the scorer's, and an example says it is one", function()
    local g = start(open())
    local answer, example = g.ns.SampleItems.Answer("chest", g.ns.db.profile)
    assertTrue(example and panel(g).note:IsShown(), "no weights of yours: the example ones")
    assertTrue(has(g, ("%.1f%%"):format(answer.comparison.columns[1].upgrade.percent)), text(g))
    g.ns.SetByPath("upgrade.source", "off")
    assertFalse(panel(g).note:IsShown())
    g.ns.SetByPath("upgrade.source", "weights")
    assertFalse(panel(g).note:IsShown(), "none of your own: no figure, as in the tooltip")
    assertFalse(has(g, "Upgrade "), text(g))
    g.ns.Preview.Show("worn", false)
    assertTrue(panel(g).note:GetText():find("Show on items you wear", 1, true) ~= nil, "why there is no block")
    g.ns.SetByPath("summary.worn", true)
    assertFalse(panel(g).note:IsShown())
end)

test("preview_samples_never_reach_client: no client function is given a sample, and Pawn is not asked", function()
    local handed = {}
    local function watch(where, holder)
        for name, fn in pairs(holder) do
            if type(fn) == "function" then
                holder[name] = function(...)
                    for i = 1, select("#", ...) do
                        local v = select(i, ...)
                        if type(v) == "table" or (type(v) == "string" and v:find("ample")) then handed[#handed + 1] = where .. name end
                    end
                    return fn(...)
                end
            end
        end
    end
    local g = open({ dualWield = true })
    g.ns.Context.Get()
    g.m.C_Item.GetItemUniquenessByID = function() return true, "", 1, 1 end
    g.m.C_TooltipInfo = { GetHyperlink = function() end }
    watch("C_Item.", g.m.C_Item)
    watch("C_TooltipInfo.", g.m.C_TooltipInfo)
    for _, name in ipairs({ "PawnScale", "PawnValue", "ItemFacts", "ItemStats", "ItemLines", "ShownLink" }) do
        g.ns.Compat[name] = function() handed[#handed + 1] = "Compat." .. name end
    end
    start(g)
    for _, name in ipairs({ "SetHyperlink", "SetItemByID", "SetInventoryItem", "ProcessInfo" }) do
        tip(g)[name] = function() handed[#handed + 1] = "tooltip " .. name end
    end
    for _, sample in ipairs(g.ns.SampleItems.List()) do
        g.ns.Preview.Show(sample.key, true)
        local answer = g.ns.SampleItems.Answer(sample.key, g.ns.db.profile)
        -- red under: a sample with a link in it, which any later reader could hand to the client
        assertTrue(type(answer.item.link) ~= "string", sample.key .. " has a link")
    end
    assertEqual(table.concat(handed, ", "), "")
end)

test("preview: your worn gear and your kept answers are untouched by it", function()
    local g = open({ links = { [5] = "mine" } })
    local ctx = g.ns.Context.Get()
    start(g)
    assertEqual(ctx.worn[5], "mine")
    assertEqual(g.ns.Context.Get(), ctx)
end)

test("preview: another player's change of specialization does not draw it again", function()
    local g = start(open())
    local builds, build = 0, g.ns.ItemTip.Build
    g.ns.ItemTip.Build = function(...) builds = builds + 1 return build(...) end
    g.m.__fire("PLAYER_SPECIALIZATION_CHANGED", "party2")
    g.m.__fireTimers()
    -- red under: an OnPreviewCharacter that does not ask whose change it was
    assertEqual(builds, 0)
    g.m.__fire("PLAYER_SPECIALIZATION_CHANGED", "player")
    g.m.__fireTimers()
    assertTrue(builds > 0, "yours does")
end)

test("preview: closed with the settings gone, it is not half faded when they come back", function()
    local g = start(open())
    local W, f = g.m.LibStub("LibKa0s-Widgets-1.0"), panel(g)
    W.FadeMode("live")
    closeSettings(g)
    -- red under: a bare Hide, which leaves the library's fade standing where it was
    assertFalse(f:IsShown())
    assertFalse(W.FadeIsFading(f) == true)
    g.ns.ToggleTestMode()
    assertTrue(shown(g), "and it opens again")
    g.ns.ToggleTestMode()
    W.FadeFinish()
    assertFalse(f:IsShown(), "a close with the settings open fades out")
    W.FadeMode(nil)
end)

test("preview_matches: the preview has the names in the same colors, and a changed one at once", function()
    local g = start(open())
    local function raws()
        g.m.__fireTimers()
        return table.concat(g.tips.texts(tip(g)), "\n")
    end
    local code = g.ns.StatColors.Code
    assertTrue(raws():find(code("intellect", true) .. "Intellect|r", 1, true) ~= nil, raws())
    assertTrue(raws():find(code("mana", false) .. "Mana|r", 1, true) ~= nil, raws())
    assertTrue(g.ns.SetByPath("colors.dim.mana", { 1, 0, 0, 1 }))
    -- red under: a preview that keeps what it drew
    assertTrue(raws():find("|cffff0000Mana|r", 1, true) ~= nil, raws())
end)
