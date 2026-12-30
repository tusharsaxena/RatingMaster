-- tests/test_debug_lines.lua — what the debug log tells of the core flow (debug-logging-§8, docs/debug.md): why a tooltip has
-- no block, your character, where the figure comes from, the game's changes that stay, the other addons, and caught errors.
local T = _G.RTM_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue
local character = dofile("tests/character.lua")
local fakePawn = dofile("tests/fake_pawn.lua")
local Tip = dofile("tests/mock_tooltip.lua")

local INT = "ITEM_MOD_INTELLECT_SHORT"
local HEADER, CHANGE = "If you replace this item, the following stat changes will occur:", "-7 Agility"

-- A game with a chest worn, another to look at and a stone nobody wears, and Blizzard's comparison as TipCompare reads it.
-- `who.also` runs on the mock too.
local function open(who, client)
    who = who or {}
    who.links = who.links or { [5] = "old" }
    local g = { who = who, stock = { new = { [INT] = 13 }, old = { [INT] = 10 }, stone = {} }, delta = { CHANGE } }
    who.change = function(m)
        g.tips = Tip.install(m)
        m.C_Item.GetItemInfo = function(link)
            if not g.stock[link] or g.loading == link then return nil end
            return link, link, 3, 60, 60, "", "", 1, link == "stone" and "" or "INVTYPE_CHEST", 1, 1, 4, 1, 1, 0, nil
        end
        m.C_Item.GetItemStats = function(link) return g.stock[link] end
        m.ITEM_DELTA_DESCRIPTION = HEADER
        g.mgr = { SetItemTooltip = function() return true end }
        m.TooltipComparisonManager = g.mgr
        m.C_TooltipComparison = { GetItemComparisonDelta = function() return g.delta end }
        if who.also then who.also(m) end
    end
    g.ns, g.m = character(client or "forever", who)
    g.tip = g.tips.tooltip("GameTooltip")
    g.tip.shoppingTooltips = { g.tips.tooltip("ShoppingTooltip1"), g.tips.tooltip("ShoppingTooltip2") }
    g.mgr.tooltip, g.mgr.comparisonIndex, g.mgr.comparisonItem = g.tip, 1, { hyperlink = "new" }
    g.mgr.compareInfo = { method = 0, item = { guid = "worn1" }, additionalItems = {} }
    return g
end

local function logged(who, client)
    local g = open(who, client)
    g.ns.State.debug = true
    return g
end

-- The lines under a tag so far, and the last of them.
local function lines(g, tag)
    local n, last = 0, ""
    for _, line in ipairs(g.ns.DebugLog.buffer) do
        if line:find("[" .. tag .. "]", 1, true) then n, last = n + 1, line end
    end
    return n, last
end

local function assertLast(g, tag, count, words)
    local n, last = lines(g, tag)
    assertTrue(last:find(words, 1, true) ~= nil, "wanted '" .. words .. "', the last line is '" .. last .. "'")
    assertEqual(n, count, last)
end

-- What the game writes on a worn item's tooltip, then its post-hooks.
local function compare(g, above, change)
    local tip = g.tip.shoppingTooltips[1]
    tip:ClearLines()
    for _, line in ipairs({ "Old Vest", above or " ", HEADER, change or CHANGE }) do tip:AddLine(line) end
    g.m.__fireHooks({ target = g.mgr, name = "SetItemTooltip" }, g.mgr, true)
end

-- ── One for each tag ──────────────────────────────────────────────────────────────────────────

test("debug_tip: why a tooltip has no block, once until it changes", function()
    local g = logged()
    -- red under: a noAnswer that writes nothing
    g.tips.show(g.tip, "stone")
    assertLast(g, "Tip", 1, "no block for stone: it is not something you wear")
    -- red under: NS.Debug in place of NS.DebugChanged in noBlock
    for _ = 1, 5 do g.tips.show(g.tip, "stone") end
    assertLast(g, "Tip", 1, "stone")
    g.tips.show(g.tip, "new")
    assertEqual(lines(g, "Tip"), 1, "a block that was drawn is not told of")
    -- red under: a drawBlock that does not forget the last line
    g.tips.show(g.tip, "stone")
    assertLast(g, "Tip", 2, "stone")
    g.tips.show(g.tip, "old")
    assertLast(g, "Tip", 3, "no block for old: you wear it")
    g.ns.SetByPath("summary.enabled", false)
    g.tips.show(g.tip, "new")
    assertLast(g, "Tip", 4, "no block for new: the block is switched off")
    -- red under: an onItem that returns without a line
    g.ns.SetByPath("visibility", "never")
    g.tips.show(g.tip, "new")
    assertLast(g, "Tip", 5, "no block: General visibility hides it now")
    g.ns.SetByPath("visibility", "always")
    g.ns.SetByPath("summary.enabled", true)
    g.tip.forbidden = true
    g.tips.show(g.tip, "new")
    assertLast(g, "Tip", 6, "no block: the tooltip may not be written on")
    g.tip.forbidden = nil
    g.tips.show(g.tip, "new", { type = 0 })
    assertLast(g, "Tip", 7, "no block: the tooltip does not say which item it shows")
    -- red under: a write that tells of the worn items' tooltips too, which get no block by design
    g.tips.show(g.tip.shoppingTooltips[1], "stone")
    assertEqual(lines(g, "Tip"), 7)
end)

test("debug_tip_loading: an item still loading, that came, or was given up", function()
    local g = logged()
    g.loading = "new"
    g.tips.show(g.tip, "new")
    assertLast(g, "Tip", 1, "no block for new: it, or an item you wear, is still loading")
    g.m.__fireTimers()
    assertEqual(lines(g, "Tip"), 1)
    g.loading = nil
    g.m.__fireTimers()
    -- red under: a follow that writes nothing
    assertLast(g, "Tip", 2, "nothing is loading any more for new")
    for _ = 1, 3 do g.tips.show(g.tip, "new") end
    assertEqual(lines(g, "Tip"), 2, "said once")

    g = logged()
    g.loading = "new"
    g.tips.show(g.tip, "new")
    -- red under: a wait that stops asking without a line
    for _ = 1, 30 do g.m.__fireTimers() end
    assertLast(g, "Tip", 2, "given up after 10 tries: new, or an item you wear, is still loading")

    g = logged()
    g.loading = "new"
    g.tips.show(g.tip, "new")
    g.who.fighting = true
    local asked, own = 0, g.tip.GetItem
    g.tip.GetItem = function(...) asked = asked + 1 return own(...) end
    -- red under: a retry that stops for the fight without a line
    g.m.__fireTimers()
    assertLast(g, "Tip", 2, "new was still loading, and is not asked for in combat")
    -- red under: a retry that asks the tooltip which item it shows before it asks for the fight
    assertEqual(asked, 0, "the game's tooltip is asked nothing in a fight")
end)

test("debug_char: who you are, once until it changes", function()
    local g = logged()
    g.ns.Context.Invalidate()
    g.ns.Context.Get()
    -- red under: a refresh that does not call tell
    assertLast(g, "Char", 1, "read MAGE, level 60: all of it could be read")
    -- red under: NS.Debug in place of NS.DebugChanged in tell
    for _ = 1, 5 do
        g.ns.addon:OnCharacterValues("UNIT_STATS", "player")
        g.ns.Context.Get()
    end
    assertEqual(lines(g, "Char"), 1)
    g.who.level = 61
    g.ns.addon:OnCharacterChanged("PLAYER_LEVEL_UP")
    g.ns.Context.Get()
    assertLast(g, "Char", 2, "level 61")
end)

test("debug_score: which source the figure took, once until it changes", function()
    local pawn = { loading = true, values = { new = { Fire = { 10, 10 } }, old = { Fire = { 5, 5 } } }, starter = { [2] = "Fire" },
        scales = { Fire = { ClassID = 8, SpecID = 2, Provider = "x", ProviderActive = true, shown = true } } }
    local g = logged({ spec = 63, also = function(m) fakePawn(m, pawn) end }, "retail")
    local ctx = g.ns.Context.Get()
    local function item(link, n) return { link = link, equipLoc = "INVTYPE_CHEST", classID = 4, subClassID = 1, stats = { intellect = n }, uncounted = {} } end
    local new, old, yours = item("new", 11), { item("old", 10) }, { [ctx.build] = { intellect = 1 } }
    local function figure(source) return g.ns.Score.Upgrade(new, old, { source = source, weights = yours }, ctx) end
    -- red under: an Upgrade that does not call tell
    figure("auto")
    assertLast(g, "Score", 1, "the figure comes from nothing yet, Pawn is still starting up (set to auto)")
    pawn.loading = false
    assertEqual(figure("auto").source, "pawn")
    assertLast(g, "Score", 2, "the figure comes from Pawn (set to auto)")
    -- red under: NS.Debug in place of NS.DebugChanged in tell
    for _ = 1, 5 do figure("auto") end
    assertEqual(lines(g, "Score"), 2)
    figure("weights")
    assertLast(g, "Score", 3, "the figure comes from your own weights (set to weights)")
    yours = {}
    figure("weights")
    assertLast(g, "Score", 4, "the figure comes from nothing (set to weights)")
    -- red under: a SampleItems.Answer that scores without `quiet`, and says "set to weights" when you did not
    g.ns.SetByPath("upgrade.source", "auto")
    local answer = g.ns.SampleItems.Answer("ring", g.ns.Live)
    assertTrue(answer.comparison ~= nil)
    assertEqual(lines(g, "Score"), 4, "the preview's samples are not told of")
end)

test("debug_compare: the game's changes were found and left, and why", function()
    local g = logged()
    compare(g)
    assertEqual(lines(g, "Compare"), 0, "hidden ones are not told of")
    assertEqual(select(3, g.ns.TipCompare.Counters()), 1)
    -- red under: a hide that returns without `leave`
    compare(g, "Somebody else's line")
    assertLast(g, "Compare", 1, "under the first worn item were found and left: the line above them is not the blank one expected")
    for _ = 1, 5 do compare(g, "Somebody else's line") end
    assertEqual(lines(g, "Compare"), 1)
    -- red under: a hide that does not forget the last line
    compare(g)
    compare(g, "Somebody else's line")
    assertEqual(lines(g, "Compare"), 2)
    compare(g, nil, "-8 Agility")
    assertLast(g, "Compare", 3, "they do not read as the client answered")
    g.delta = nil
    g.mgr.compareInfo = { method = 0, item = { guid = "worn2" }, additionalItems = {} }
    compare(g)
    assertLast(g, "Compare", 4, "the client did not say what they are")
end)

test("debug_init: Pawn and RatingBuster, there or not, held until logging is turned on", function()
    local function told(also)
        local g = open({ also = also })
        -- red under: NS.Debug in place of NS.DebugAtEnable, whose line is lost at login
        g.ns.DebugLog:SetEnabled(true)
        for _, line in ipairs(g.ns.DebugLog.buffer) do
            if line:find("RatingBuster", 1, true) then
                assertTrue(line:find("[Init]", 1, true) ~= nil, line)
                return line:match("Pawn: .*$")
            end
        end
    end
    assertEqual(told(), "Pawn: not there, RatingBuster: not there")
    assertEqual(told(function(m)
        fakePawn(m, { values = {} })
        m.C_AddOns.IsAddOnLoaded = function(name) return name == "RatingBuster", true end
    end), "Pawn: loaded, RatingBuster: loaded")
end)

test("debug_compat: a caught error has one line, whichever file caught it", function()
    local g = logged()
    local Compat = g.ns.Compat
    local function raise(words) return function() error(words, 0) end end
    g.m.C_Item.GetItemLinkByGUID = raise("no such guid")
    -- red under: a bare pcall in Compat.TooltipLink
    for _ = 1, 5 do assertEqual(Compat.TooltipLink({ guid = "Item-1", hyperlink = "new" }), "new") end
    assertLast(g, "Compat", 1, "C_Item.GetItemLinkByGUID raised: no such guid")
    g.m.C_Item.GetItemLinkByGUID = raise("another reason")
    Compat.TooltipLink({ guid = "Item-1" })
    assertLast(g, "Compat", 2, "another reason")
    -- red under: a bare pcall in Compat.Call
    g.m.UnitLevel = raise("no level")
    Compat.Read("number", 1, "UnitLevel", "player")
    assertLast(g, "Compat", 3, "UnitLevel raised: no level")
    -- red under: a bare pcall in Compat.OnPawnWindowClosed
    g.m.PawnUIFrame = { HookScript = raise("no hook") }
    assertEqual(Compat.OnPawnWindowClosed(function() end), false)
    assertLast(g, "Compat", 4, "PawnUIFrame.HookScript raised: no hook")
    -- red under: a bare pcall in Compat.ComparisonLines
    g.m.C_TooltipComparison.GetItemComparisonDelta = raise("no delta")
    assertEqual(Compat.ComparisonLines(g.mgr, true, true), nil)
    assertLast(g, "Compat", 5, "the comparison's lines raised: no delta")
    -- red under: a caught that joins an error that is no string
    Compat.Try("a table", raise({}))
    assertLast(g, "Compat", 6, "a table raised: an error that is a table")
end)

-- ── What costs nothing, and what is hidden ────────────────────────────────────────────────────

test("debug_off: with logging off nothing is written and nothing is built", function()
    local g = open()
    local ns, built = g.ns, 0
    ns.SafeToString = function() built = built + 1 return "" end      -- the log makes text of every value through it
    local before = #ns.DebugLog.buffer
    g.tips.show(g.tip, "stone")
    g.loading = "new"
    g.tips.show(g.tip, "new")
    for _ = 1, 12 do g.m.__fireTimers() end
    g.loading = nil
    g.tips.show(g.tip, "new")
    compare(g, "Somebody else's line")
    ns.Context.Invalidate()
    ns.Context.Get()
    ns.Compat.Try("a call", error, "no", 0)
    -- red under: a D.DebugChanged asked with a value made into text first
    assertEqual(built, 0)
    assertEqual(#ns.DebugLog.buffer, before)

    -- A thousand errors, each with words of its own that are there before the count.
    local words, item = {}, { type = 0, hyperlink = "stone" }
    for i = 1, 1000 do words[i] = "error number " .. i end
    local function bytesOf(fn)
        fn(1)
        collectgarbage()
        collectgarbage("stop")
        local from = collectgarbage("count")
        for i = 1, 1000 do fn(i) end
        local made = (collectgarbage("count") - from) * 1024
        collectgarbage("restart")
        return made
    end
    -- red under: an `answered` that does not ask for NS.State.debug, and joins the key for nobody
    local errors = bytesOf(function(i) ns.Compat.Try("a call", error, words[i], 0) end)
    assertTrue(errors < 1024, errors .. " bytes for a thousand errors")
    -- red under: a noBlock that joins the link and the reason itself
    local links = {}
    for i = 1, 1000 do links[i] = "stone" .. i g.stock[links[i]] = {} end
    g.m.C_Item.GetItemInfo = function(link) return link, link, 3, 60, 60, "", "", 1, "", 1, 1, 4, 1, 1, 0, nil end
    local answer = ns.Answer.For
    ns.Answer.For = function() return nil end
    local tips = bytesOf(function(i)
        item.hyperlink = links[i]
        g.tips.repost(g.tip, links[i], item)
    end)
    ns.Answer.For = answer
    assertTrue(tips < 1024, tips .. " bytes for a thousand tooltips without a block")
end)

test("debug_secret: a hidden value is named and never shown, joined or compared", function()
    local restore
    local g = logged({ hide = T.secret, also = function(m) restore = T.installSecretValue(m) end })
    local ok, err = pcall(function()
        g.ns.Context.Invalidate()
        g.ns.Context.Get()
        -- red under: a tell that says all of it could be read
        assertLast(g, "Char", 1, "some of it could not be read yet")
        g.tips.show(g.tip, "new", { type = 0, guid = T.secret("Item-1"), hyperlink = "new" })
        assertLast(g, "Tip", 1, "no block: the tooltip does not say which item it shows")
        g.m.C_Item.GetItemInfo = function() return T.secret("Vest") end
        g.tips.show(g.tip, "ring")
        -- red under: a WHY without "secret", which says it is not something you wear
        assertLast(g, "Tip", 2, "no block for ring: the game hides a value it needs")
        -- red under: a follow that takes a hidden value for one that has loaded
        g.m.C_Item.GetItemInfo = function() return nil end
        g.tips.show(g.tip, "ring")
        g.m.C_Item.GetItemInfo = function() return T.secret("Vest") end
        g.tips.show(g.tip, "ring")
        assertLast(g, "Tip", 4, "no block for ring: the game hides a value it needs")
        compare(g, T.secret(" "))
        assertLast(g, "Compare", 1, "the line above them is not the blank one expected")
        compare(g, nil, T.secret(CHANGE))
        assertLast(g, "Compare", 2, "they do not read as the client answered")
        -- red under: a `caught` that does not ask Compat.IsSecret first
        g.ns.Compat.Try("a call", error, T.secret("words"), 0)
        assertLast(g, "Compat", 1, "a call raised: an error whose words are hidden")
        for _, line in ipairs(g.ns.DebugLog.buffer) do
            assertTrue(not line:find("<secret>", 1, true), "a hidden value got as far as the log: " .. line)
        end
    end)
    restore()
    if not ok then error(err, 0) end
end)
