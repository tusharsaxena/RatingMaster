-- tests/test_tip_lines.lua — the text on an item's own lines, end to end: modules/TipLines.lua and ItemTip.lua over the
-- reader and converter, on the tooltip double (tests/mock_tooltip.lua), with the client's own strings.
local T = _G.RTM_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue
local character = dofile("tests/character.lua")
local Tip = dofile("tests/mock_tooltip.lua")
local STRINGS = dofile("tests/fixture_item_strings.lua")

local TYPES = { None = 0, ItemEnchantmentPermanent = 15, DisabledLine = 42, ItemSpellTriggerOnUse = 44,
                ItemSpellTriggerOnEquip = 45 }
local EQUIP, ENCHANT, USE = TYPES.ItemSpellTriggerOnEquip, TYPES.ItemEnchantmentPermanent, TYPES.ItemSpellTriggerOnUse
local GRAY = { r = 0.5, g = 0.5, b = 0.5 }
local INT, STA, SHIT = "ITEM_MOD_INTELLECT_SHORT", "ITEM_MOD_STAMINA_SHORT", "ITEM_MOD_HIT_SPELL_RATING_SHORT"

local SPELL_HIT = "Equip: Increases your spell hit rating by 16."
local function vest()
    return { stats = { [INT] = 13, RESISTANCE0_NAME = 92, [SHIT] = 16 }, lines = {
        "Soulbound", "92 Armor", "+13 Intellect", "Durability 80 / 80", { SPELL_HIT, EQUIP },
        { "Equip: Increases damage and healing done by magical spells and effects by up to 27.", EQUIP },
        "Bloodvine Garb (0/3)", { "(3) Set: Improves spell hit by 20.", 0, GRAY },
    } }
end

-- A game whose items are `stock`, { [link] = { stats, lines, equipLoc } }, a line being a string or { text, type, color }.
local function open(stock, who, client, lang)
    who = who or {}
    local g = { stock = stock, who = who, keys = {} }
    who.change = function(m)
        for name, text in pairs(STRINGS[lang or "enUS"]) do m[name] = text end
        g.tips = Tip.install(m)
        m.Enum.TooltipDataLineType = TYPES
        m.C_Item.GetItemInfo = function(link)
            local have = stock[link]
            if not have or have.unloaded then return nil end
            return link, link, 3, 60, 60, "", "", 1, have.loc or "INVTYPE_CHEST", 1, 1, 4, 1, 1, 0, nil
        end
        m.C_Item.GetItemStats = function(link) return stock[link] and stock[link].stats end
        m.C_TooltipInfo = { GetHyperlink = function(link)
            local lines = { { type = 0, leftText = "Item" } }
            for i, line in ipairs(stock[link].lines) do
                if type(line) ~= "table" then line = { line } end
                lines[i + 1] = { leftText = line[1], type = line[2] or 0, leftColor = line[3] }
            end
            return { type = 0, lines = lines }
        end }
        m.IsShiftKeyDown = function() return g.keys.shift == true end
    end
    g.ns, g.m = character(client or "forever", who)
    for link, item in pairs(stock) do g.tips.lines[link] = item.lines end
    g.tip = g.tips.tooltip("GameTooltip")
    g.cfg = g.ns.db.profile.lines
    g.ns.db.profile.summary.enabled = false          -- the block has a suite of its own
    return g
end

local function bare(text) return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

-- The tooltip's lines after a hover, without colors.
local function hover(g, link, tip)
    tip = tip or g.tip
    g.tips.show(tip, link)
    local out = {}
    for i, text in ipairs(g.tips.texts(tip)) do out[i] = bare(text) end
    return out
end

local function one(line, stats, who, client)
    local g = open({ item = { stats = stats, lines = { line } } }, who, client)
    return hover(g, "item")[2], g
end

test("lines_vest: each stat says what it gives, and the rest of the vest is as the game wrote it", function()
    local lines = hover(open({ vest = vest() }), "vest")
    assertEqual(lines[2], "Soulbound")
    assertEqual(lines[3], "92 Armor")
    assertEqual(lines[4], "+13 Intellect › +195 MP, +0.22% spell crit")
    assertEqual(lines[5], "Durability 80 / 80")
    -- red under: the text after the sentence's own stop, or "+1.60% spell hit" on a line that says so already
    assertEqual(lines[6], "Equip: Increases your spell hit rating by 16. › +1.60%")
    assertEqual(lines[7], "Equip: Increases damage and healing done by magical spells and effects by up to 27.")
    assertEqual(lines[8], "Bloodvine Garb (0/3)")
    assertEqual(lines[9], "(3) Set: Improves spell hit by 20. › +2.00%")
end)

test("lines: the text is in the skin's quiet gray after an arrow, and the line keeps its own color", function()
    local g = open({ vest = vest() })
    hover(g, "vest")
    local r, gr, b = g.ns.SkinColor("gtip.muted")
    local code = ("|cff%02x%02x%02x"):format(math.floor(r * 255 + 0.5), math.floor(gr * 255 + 0.5), math.floor(b * 255 + 0.5))
    assertEqual(g.tip.lines[4].left, "+13 Intellect " .. code .. "› +195 MP, +0.22% spell crit|r")
    assertEqual(g.tip.lines[6].left, "Equip: Increases your spell hit rating by 16. " .. code .. "› +1.60%|r")
end)

-- EllesmereUI's Simplified Stats colors the amount and the stat's name, in a callback that runs before ours.
local function recolor(text)
    local sign, amount, name = text:match("^([+-]?)([%d,.]+) (%a+)$")
    return amount and ("|cff1eff00%s%s|r |cffc79c6e%s|r"):format(sign, amount, name) or nil
end

test("lines_recolored: a line another addon colored first still says what it gives, in that addon's colors", function()
    local g = open({ vest = vest() })
    g.tips.recolor = recolor
    local lines = hover(g, "vest")
    -- red under: the line looked up by its text alone, colors and all
    assertEqual(lines[4], "+13 Intellect › +195 MP, +0.22% spell crit")
    assertEqual(lines[3], "92 Armor")
    assertEqual(lines[6], "Equip: Increases your spell hit rating by 16. › +1.60%")
    assertEqual(g.tip.lines[4].left:sub(1, 37), "|cff1eff00+13|r |cffc79c6eIntellect|r")
    assertEqual(hover(g, "vest")[4], "+13 Intellect › +195 MP, +0.22% spell crit", "and on the next hover")
    assertEqual(g.tip.lines[6].left:sub(-2), "|r")
end)

local AGILITY = { ITEM_MOD_AGILITY_SHORT = 10 }

test("lines_core_first: the results set to Always in short names, and those set to With Shift with the key", function()
    local core, g = one("+10 Agility", AGILITY, { class = "HUNTER" })
    -- red under: every result at once, which the owner found too long
    assertEqual(core, "+10 Agility › +20 RAP, +0.50% ranged crit")
    g.keys.shift = true
    local all = hover(g, "item")[2]
    assertEqual(all:sub(1, #core), core, "the same first, then the rest")
    for _, more in ipairs({ "+10 AP", "+0.50% crit", "+20 armor", "dodge" }) do
        assertTrue(all:find(more, #core, true) ~= nil, more .. " in " .. all)
    end
    -- The game wraps the line at the tooltip's width; a row ended by us as well is ragged there.
    assertTrue(not all:find("\n", 1, true), all)
end)

test("lines_your_list: your own order and choices are followed, and Never is never said", function()
    local _, g = one("+10 Agility", AGILITY, { class = "HUNTER" })
    local build = g.ns.Context.Get().build
    g.ns.db.profile.stats.lists = { [build] = { { key = "dodge", when = "shift" }, { key = "armor", when = "always" },
        { key = "rangedAttackPower", when = "never" }, { key = "rangedCrit", when = "never" } } }
    assertEqual(hover(g, "item")[2], "+10 Agility › +20 armor", "your list edited shows on the next hover")
    g.keys.shift = true
    local all = hover(g, "item")[2]
    assertEqual(all:sub(1, #"+10 Agility › +0.50% dodge, +20 armor"), "+10 Agility › +0.50% dodge, +20 armor")
    assertTrue(not all:find("RAP", 1, true) and not all:find("ranged", 1, true), all)
end)

test("lines_only_with_key: a line that gives nothing you set to Always is as the game wrote it until the key", function()
    local spirit, g = one("+10 Spirit", { ITEM_MOD_SPIRIT_SHORT = 10 }, { class = "HUNTER" }, "forever")
    assertEqual(spirit, "+10 Spirit")
    g.keys.shift = true
    assertTrue(hover(g, "item")[2]:find("+10 Spirit › ", 1, true) == 1, g.tip.lines[2].left)
end)

test("lines_key: the setting's key counts, on a worn item's tooltip too, and full detail may be on for good", function()
    local stock = { item = { stats = AGILITY, lines = { "+10 Agility" } } }
    local g = open(stock, { class = "HUNTER", links = { [5] = "item" } })
    local worn, summary = g.tips.tooltip("ShoppingTooltip1"), g.ns.db.profile.summary
    local core = hover(g, "item")[2]
    assertEqual(hover(g, "item", worn)[2], core, "the worn item beside it")
    g.keys.shift = true
    local all = hover(g, "item")[2]
    assertTrue(#all > #core)
    assertEqual(hover(g, "item", worn)[2], all)
    summary.detail = "ctrl"
    assertEqual(hover(g, "item")[2], core, "Shift is not the key now")
    g.keys.shift, summary.detail = false, "always"
    assertEqual(hover(g, "item")[2], all)
end)

test("lines_key_refill: with the block off the key still brings a tooltip's lines, if it changes any", function()
    local stock = { item = { stats = AGILITY, lines = { "+10 Agility" } }, dull = { stats = { [STA] = 10 }, lines = { "+10 Stamina" } } }
    local g = open(stock, { class = "HUNTER" }, "forever")
    hover(g, "item")
    g.m.__fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
    assertEqual(g.tip.refreshes, 1, "red under: the key asked for only when there is a block")
    g.keys.shift = true
    hover(g, "item")
    g.m.__fire("MODIFIER_STATE_CHANGED", "LSHIFT", 0)
    assertEqual(g.tip.refreshes, 2, "and takes them away again")
    g.keys.shift = false
    hover(g, "dull")
    g.m.__fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
    assertEqual(g.tip.refreshes, 2, "a refill that can only flicker")
    g.cfg.enabled = false
    hover(g, "item")
    g.m.__fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
    assertEqual(g.tip.refreshes, 2, "nothing of ours on it")
end)

test("lines_idempotent: a line is written once, however often the tooltip is told of", function()
    local g = open({ vest = vest() })
    local first = table.concat(hover(g, "vest"), "\n")
    local sets = g.tip.sets
    g.tips.repost(g.tip, "vest")
    g.keys.shift = true
    g.tips.repost(g.tip, "vest")
    assertEqual(g.tip.sets, sets)
    g.keys.shift = false
    assertEqual(table.concat(hover(g, "vest"), "\n"), first, "and the same again after a clear")
end)

test("lines_unknown_left_alone: words of no client string, use effects and grayed lines", function()
    local item = { stats = { [INT] = 13 }, lines = {
        "+13 Intellect", "Equip: Has 16% chance to do 13 things.", { "Use: Increases spell power by 40.", USE },
        { "+10 Stamina", 0, GRAY }, "+3 Merriment", "Only fits a Rating Master (13)" } }
    local lines = hover(open({ item = item }), "item")
    for i = 2, #item.lines do
        local line = item.lines[i]
        assertEqual(lines[i + 1], type(line) == "table" and line[1] or line)
    end
end)

test("lines: a number is only taken for the game's when no other line could mean it", function()
    -- GetItemStats' 16 spell hit is in one of these lines, and nothing says which.
    local other = "Equip: Does something 16 times."
    local lines = hover(open({ item = { stats = { [SHIT] = 16 }, lines = { { other, EQUIP }, { SPELL_HIT, EQUIP } } } }), "item")
    assertEqual(lines[2], other)
    assertEqual(lines[3], SPELL_HIT)
    -- And here one line could be either of two stats.
    local twice = { stats = { [SHIT] = 16, ITEM_MOD_CRIT_SPELL_RATING_SHORT = 16 }, lines = { { SPELL_HIT, EQUIP } } }
    assertEqual(hover(open({ item = twice }), "item")[2], SPELL_HIT)
end)

test("lines: what a line prints itself is not said again", function()
    assertEqual((one("Equip: Improves your chance to hit by 1.6%.", { ITEM_MOD_HIT_RATING_SHORT = 16 }, { class = "ROGUE" })),
        "Equip: Improves your chance to hit by 1.6%.")
    assertEqual((one("Equip: +20 Attack Power.", nil, { class = "ROGUE" })), "Equip: +20 Attack Power.")
end)

test("lines: plain hit is a caster's spell hit, on the line and in the block, and a melee-only rating is not", function()
    local mage = { class = "MAGE" }
    local line, g = one("+16 Hit", { ITEM_MOD_HIT_RATING_SHORT = 16 }, mage, "forever")
    assertEqual(line, "+16 Hit › +1.60%")
    g.ns.db.profile.summary.enabled = true
    assertTrue(table.concat(hover(g, "item"), "\n"):find("Spell hit", 1, true) ~= nil, "a row in the block")
    assertEqual((one("+14 Critical Strike", { ITEM_MOD_CRIT_RATING_SHORT = 14 }, mage, "forever")), "+14 Critical Strike › +1.00%")
    assertEqual((one("+16 Hit (Melee)", { ITEM_MOD_HIT_MELEE_RATING_SHORT = 16 }, mage, "forever")), "+16 Hit (Melee)")
end)

test("lines: the item's own line and its enchant's share the stat between them", function()
    local g = open({ item = { stats = { [INT] = 12 }, lines = { "+12 Intellect", { "Enchanted: Intellect +4", ENCHANT } } } })
    local lines = hover(g, "item")
    assertEqual(lines[2], "+12 Intellect › +180 MP, +0.20% spell crit")
    assertEqual(lines[3], "Enchanted: Intellect +4 › +60 MP, +0.07% spell crit")
end)

test("lines: a line of two stats adds up both, and names a percentage", function()
    local stats = { [STA] = 5, ITEM_MOD_CRIT_RATING_SHORT = 28 }
    local line, g = one("+5 Stamina and +28 Critical Strike", stats, { class = "MAGE", primary = 4 }, "retail")
    assertEqual(line, "+5 Stamina and +28 Critical Strike › +50 HP, +2.00% crit")
    g.stock.item.lines[1] = "+28 Critical Strike"
    g.ns.Answer.Drop()
    assertEqual(hover(g, "item")[2], "+28 Critical Strike › +2.00%")
end)

test("lines: a figure from a published formula has its mark, unless you switched the marks off", function()
    local g = open({ vest = vest() })
    local answer = g.ns.Answer.For("vest")
    answer.result.mana.estimate = true
    assertEqual(hover(g, "vest")[4], "+13 Intellect › ~+195 MP, +0.22% spell crit")
    g.ns.db.profile.summary.estimates = false
    assertEqual(hover(g, "vest")[4], "+13 Intellect › +195 MP, +0.22% spell crit")
end)

test("lines_secret_skipped: a line whose text the game hides is not touched, and the others are", function()
    local g = open({ vest = vest() })
    hover(g, "vest")
    local restore = T.installSecretValue(g.m)
    local hidden = T.secret("+13 Intellect")
    g.tips.lines.vest = { hidden, "+13 Intellect" }
    g.tips.show(g.tip, "vest")
    assertTrue(rawequal(g.tip.lines[2].left, hidden), "written over")
    assertEqual(bare(g.tip.lines[3].left), "+13 Intellect › +195 MP, +0.22% spell crit")
    restore()
end)

test("lines_german_strings: a German client's lines are known by its own words", function()
    local g = open({ item = { stats = { [INT] = 13, [SHIT] = 16 }, lines = {
        "92 Rüstung", "+13 Intelligenz", { "Anlegen: Erhöht den Zaubertrefferwert um 16.", EQUIP } } } }, nil, nil, "deDE")
    local lines = hover(g, "item")
    assertEqual(lines[2], "92 Rüstung")
    assertEqual(lines[3], "+13 Intelligenz › +195 MP, +0.22% spell crit")
    assertEqual(lines[4], "Anlegen: Erhöht den Zaubertrefferwert um 16. › +1.60%")
end)

test("lines: a worn-item tooltip gets the text and no block, another addon's gets nothing", function()
    local g = open({ vest = vest() }, { links = { [5] = "vest" } })
    g.ns.db.profile.summary.enabled, g.ns.db.profile.summary.worn = true, true
    for _, name in ipairs({ "ShoppingTooltip1", "ItemRefShoppingTooltip2" }) do
        local lines = hover(g, "vest", g.tips.tooltip(name))
        assertEqual(lines[4], "+13 Intellect › +195 MP, +0.22% spell crit", name)
        assertEqual(#lines, 9, name)
    end
    assertEqual(hover(g, "vest", g.tips.tooltip("SomeAddonsTooltip"))[4], "+13 Intellect")
    local forbidden = g.tips.tooltip("ShoppingTooltip2")
    forbidden.forbidden = true
    assertEqual(hover(g, "vest", forbidden)[4], "+13 Intellect")
end)

test("lines: the block and the lines have a switch each", function()
    local g = open({ vest = vest() })
    g.cfg.enabled = false
    assertEqual(hover(g, "vest")[4], "+13 Intellect")
    g.ns.db.profile.summary.enabled = true
    local lines = hover(g, "vest")
    assertEqual(lines[4], "+13 Intellect")
    assertTrue(#lines > 9, "the block is there")
    g.cfg.enabled = true
    lines = hover(g, "vest")
    assertTrue(#lines > 9 and lines[4]:find("MP", 1, true) ~= nil, "both")
    g.ns.SetByPath("enabled", false)
    assertEqual(hover(g, "vest")[4], "+13 Intellect")
end)

test("lines: an item still loading gets its text later, all of it", function()
    local g = open({ item = { stats = { ITEM_MOD_AGILITY_SHORT = 10 }, lines = { "+10 Agility" }, unloaded = true } },
        { class = "ROGUE" })
    assertEqual(hover(g, "item")[2], "+10 Agility")
    g.stock.item.unloaded = nil
    local shows = g.tip.shows
    g.m.__fireTimers()
    assertTrue(g.tip.lines[2].left:find("AP", 1, true) ~= nil, g.tip.lines[2].left)
    assertEqual(g.tip.shows, shows + 1, "the tooltip makes room for the longer line")
    assertTrue(g.tip.lines[2].left:find("+0.50% crit", 1, true) ~= nil, g.tip.lines[2].left)
end)

test("lines: a repeat hover makes no garbage of ours", function()
    local g = open({ vest = vest() })
    for _ = 1, 3 do hover(g, "vest") end
    local data, texts = { type = 0, hyperlink = "vest" }, {}
    for i, line in ipairs(g.tips.lines.vest) do texts[i + 1] = type(line) == "table" and line[1] or line end
    local function again()
        g.tip:__fire("OnTooltipCleared")
        for i, text in pairs(texts) do g.tip.lines[i].left = text end
        g.tips.repost(g.tip, "vest", data)
    end
    for _ = 1, 5 do again() end
    collectgarbage("collect") collectgarbage("stop")
    local before = collectgarbage("count")
    for _ = 1, 500 do again() end
    local grown = collectgarbage("count") - before
    collectgarbage("restart")
    assertTrue(g.tip.lines[4].left:find("MP", 1, true) ~= nil, "written each time")
    assertTrue(grown < 6, ("%.1f KB in 500 hovers"):format(grown))          -- as in test_item_tip.lua
end)
