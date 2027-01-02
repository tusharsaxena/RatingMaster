-- tests/test_use_effects.lua — "Use:" effects that raise a stat for a while: modules/UseEffect.lua over defaults/UseEffects.lua,
-- and what the reader, the comparer, the upgrade figure and the tooltip make of one. Each case names its client.
local T = _G.RTM_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue
local character = dofile("tests/character.lua")
local fakePawn = dofile("tests/fake_pawn.lua")
local Tip = dofile("tests/mock_tooltip.lua")
local STRINGS = dofile("tests/fixture_item_strings.lua")

local TYPES = { None = 0, ItemSpellTriggerOnUse = 44, ItemSpellTriggerOnEquip = 45 }
local USE = TYPES.ItemSpellTriggerOnUse
local STA, INT = "ITEM_MOD_STAMINA_SHORT", "ITEM_MOD_INTELLECT_SHORT"

-- The trinket of the first smoke round: 33 Agility for 30 sec every 5 min, and more beside an elemental.
local FANG = 1315878
local FANG_LINE = "Use: Increase your agility by 33 for 30 sec.  If there is an elemental nearby, gain an additional 33. (5 Min Cooldown)"
-- 280 attack power for 20 sec every 2 min.
local ROWS = { forever = { [1] = "20 120 attackPower,rangedAttackPower", [2] = "15 90 spellDamage,healing not 40", [3] = "60 120 spellHit,hit,rangedHit" },
               retail = { [1] = "20 120 haste", [2] = "15 90 mastery not 40", [3] = "60 120 crit" } }
local AP = "Use: Increases attack power by 280 for 20 sec. (2 Min Cooldown)"

local function near(got, want, what) assertTrue(math.abs(got - want) < 0.0001, (what or "") .. " expected " .. want .. ", got " .. tostring(got)) end

-- A game whose items are `stock`, { [link] = { stats, lines, spell, loc } }.
local function open(stock, who, client)
    who = who or {}
    local g, more = { who = who }, who.change
    who.change = function(m)
        for name, text in pairs(STRINGS.enUS) do m[name] = text end
        g.tips = Tip.install(m)
        m.Enum.TooltipDataLineType = TYPES
        m.C_Item.GetItemInfo = function(link)
            local have = stock[link]
            if not have then return nil end
            return link, link, 3, 60, 60, "", "", 1, have.loc or "INVTYPE_CHEST", 1, 1, 4, 1, 1, 0, nil
        end
        m.C_Item.GetItemStats = function(link) return stock[link] and stock[link].stats or {} end
        m.C_Item.GetItemSpell = function(link) if stock[link].spell then return "Some spell", stock[link].spell end end
        m.C_TooltipInfo = { GetHyperlink = function(link)
            local lines = { { type = 0, leftText = "Item" } }
            for i, line in ipairs(stock[link].lines or {}) do
                if type(line) ~= "table" then line = { line } end
                lines[i + 1] = { leftText = line[1], type = line[2] or 0 }
            end
            return { type = 0, lines = lines }
        end }
        if more then more(m) end
    end
    g.ns, g.m = character(client or "forever", who)
    if not who.data then g.ns.UseEffects = ROWS end
    for link, item in pairs(stock) do g.tips.lines[link] = item.lines or {} end
    g.tip = g.tips.tooltip("GameTooltip")
    return g
end

local function bare(text) return (text:gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function hover(g, link)
    g.tips.show(g.tip, link)
    local out = {}
    for i, text in ipairs(g.tips.texts(g.tip)) do out[i] = bare(text) end
    return table.concat(out, "\n"), out
end
local function has(text, words) assertTrue(text:find(words, 1, true) ~= nil, words .. " is not in\n" .. text) end
local function hasNot(text, words) assertTrue(text:find(words, 1, true) == nil, words .. " is in\n" .. text) end

local function use(text, spell, client)
    local g = open({ it = { spell = spell or 1 } }, nil, client)
    return g.ns.UseEffect.Read("it", text)
end

-- ── Reading a line ────────────────────────────────────────────────────────────────────────────

test("use_effect_read: the amount is the number that is neither the seconds nor the cooldown", function()
    local got, more = use(AP)
    assertEqual(got.stats.attackPower, 280)
    assertEqual(got.stats.rangedAttackPower, 280)
    assertEqual(got.seconds, 20)
    assertEqual(got.cooldown, 120)
    near(got.share, 1 / 6)
    assertEqual(more, false)
    assertEqual(use(AP, 1, "retail").stats.haste, 280)
    -- An amount that is the same number as the cooldown's or the seconds.
    assertEqual(use("Use: Increases attack power by 20 for 20 sec. (2 Min Cooldown)").stats.attackPower, 20)
    assertEqual(use("Use: Increases attack power by 2 for 20 sec. (2 Min Cooldown)").stats.attackPower, 2)
    assertEqual(use("Use: Increases attack power by 1,280 for 20 sec. (2 Min Cooldown)").stats.attackPower, 1280)
    -- The other numbers the data names, and a minute written as one.
    assertEqual(use("Use: Up to 75 more damage for 15 sec, and slower by 40%. (1 Min 30 Sec Cooldown)", 2).stats.healing, 75)
    assertEqual(use("Use: Hit rating up by 30 for 1 min. (2 Min Cooldown)", 3).stats.hit, 30)
end)

test("use_effect_read: an amount that is the same number as its length", function()
    assertEqual(use("Use: Hit rating up by 60 for 1 min. (2 Min Cooldown)", 3).stats.hit, 60, "red under: 1, the minute")
    assertEqual(use("Use: Hit rating up by 1 for 1 min. (2 Min Cooldown)", 3).stats.hit, 1)
    assertEqual(use("Use: Hit rating up by 30 for 60 sec. (2 Min Cooldown)", 3).stats.hit, 30)
end)

test("use_effect_read: any language, since no word of the line is read", function()
    assertEqual(use("Benutzen: Erhöht 20 Sek. lang Eure Angriffskraft um 280. (2 Min. Abklingzeit)").stats.attackPower, 280)
    assertEqual(use("사용 효과: 20초 동안 전투력이 280만큼 증가합니다. (2분 재사용 대기시간)").stats.attackPower, 280)
    assertEqual(use("使用：攻击强度提高280点，持续20秒。（2分钟冷却）").stats.attackPower, 280)
end)

test("use_effect_read: a line that does not fit the data gives nothing", function()
    assertEqual(use("Use: Increases attack power by 280 for 12 sec. (2 Min Cooldown)"), nil, "other seconds")
    assertEqual(use("Use: Increases attack power by 280 and haste by 30 for 20 sec. (2 Min Cooldown)"), nil, "two amounts")
    assertEqual(use("Use: Something for 20 sec. (2 Min Cooldown)"), nil, "none")
    assertEqual(use(AP, 99), nil, "a spell that is not in the data")
    local g = open({ it = {} })
    assertEqual(g.ns.UseEffect.Read("it", AP), nil, "an item without a spell")
end)

test("use_effect_data: every row is well formed and names stats this client has", function()
    for _, client in ipairs({ "forever", "retail" }) do
        local g = open({}, { data = true }, client)
        local rows = 0
        for spell, row in pairs(g.ns.UseEffects[client]) do
            rows = rows + 1
            local seconds, cooldown, keys, rest = row:match("^(%d+) (%d+) ([%w,]+)(.*)$")
            assertTrue(seconds ~= nil and tonumber(seconds) <= 120 and tonumber(cooldown) >= tonumber(seconds), client .. " " .. spell .. ": " .. row)
            assertTrue(rest:gsub(" not [%d,]+", ""):gsub(" more", "") == "", client .. " " .. spell .. ": " .. row)
            local given = {}
            for key in keys:gmatch("[^,]+") do
                assertTrue(g.ns.Catalog.Has(key), client .. " " .. spell .. " " .. key)
                -- red under: "hitPercent,spellHitPercent", which counts spell hit twice
                for _, result in ipairs(g.ns.Catalog.Get(key).gives or { key }) do
                    assertTrue(not given[result], client .. " " .. spell .. " gives " .. result .. " twice")
                    given[result] = true
                end
            end
        end
        assertTrue(rows > 50, client)
    end
end)

-- ── In the item ───────────────────────────────────────────────────────────────────────────────

test("use_effect_item: it is no stat of the item, and a part that depends is still listed", function()
    local g = open({ fang = { stats = { [STA] = 5 }, lines = { { FANG_LINE, USE } }, spell = FANG },
                     plain = { lines = { { AP, USE } }, spell = 1 },
                     heal = { lines = { { "Use: Heals you for 100.", USE } }, spell = 7 } }, { data = true })
    local item = g.ns.Reader.Read("fang")
    assertEqual(item.stats.agility, nil, "red under: 33 Agility counted as if it were always there")
    assertEqual(item.stats.stamina, 5)
    -- The line prints 33 twice: the one that is sure, and the one beside an elemental.
    assertEqual(item.use and item.use.stats.agility, 33)
    near(item.use.share, 0.1)
    assertEqual(#item.uncounted, 1, "the part beside an elemental")
    assertEqual(#g.ns.Reader.Read("heal").uncounted, 1)
    g.ns.UseEffects = ROWS
    item = g.ns.Reader.Read("plain")
    assertEqual(item.use.stats.attackPower, 280)
    assertEqual(#item.uncounted, 0)
end)

-- ── The upgrade figure ────────────────────────────────────────────────────────────────────────

local function thing(stats, more)
    local out = { link = more and more.link or "x", equipLoc = "INVTYPE_TRINKET", classID = 4, subClassID = 0, stats = stats, uncounted = {} }
    for k, v in pairs(more or {}) do out[k] = v end
    return out
end
local function up(stats, seconds, cooldown) return { stats = stats, seconds = seconds, cooldown = cooldown, share = seconds / cooldown } end

test("use_effect_score: your weights count it spread over its cooldown, on both sides, by the switch", function()
    local g = open({})
    local ctx = g.ns.Context.Get()
    local cfg = { source = "weights", weights = { [ctx.build] = { stamina = 1 } } }
    local new, old = thing({ stamina = 10 }, { use = up({ stamina = 60 }, 20, 120) }), thing({ stamina = 10 })
    near(g.ns.Score.Upgrade(new, { old }, cfg, ctx).percent, 100)
    near(g.ns.Score.Upgrade(old, { new }, cfg, ctx).percent, 50)
    cfg.useEffects = false
    assertEqual(g.ns.Score.Upgrade(new, { old }, cfg, ctx).kind, "same")
    cfg.useEffects = true
    near(g.ns.Score.Upgrade(new, { old }, cfg, ctx).percent, 100)
end)

test("use_effect_score: Pawn is asked what the average is worth, by its own names", function()
    local pawn = { values = { new = { ["Mage: Fire"] = { 20, 20 } }, old = { ["Mage: Fire"] = { 20, 20 } } },
                   scales = { ["Mage: Fire"] = { ClassID = 8, SpecID = 2, Provider = "x", ProviderActive = true, shown = true } },
                   starter = { [2] = "Mage: Fire" }, worth = { ["Mage: Fire"] = { SpellPower = 0.5, SpellDamage = 100, Healing = 100 } } }
    local g = open({}, { spec = 63, change = function(m) fakePawn(m, pawn) end })
    local ctx = g.ns.Context.Get()
    local new = thing({}, { link = "new", use = up({ spellDamage = 120, healing = 120 }, 20, 120) })
    local got = g.ns.Score.Upgrade(new, { thing({}, { link = "old" }) }, { source = "pawn", weights = {} }, ctx)
    assertEqual(got.source, "pawn")
    near(got.percent, 50)                                    -- 20 points at half a point each, on top of 20
    got = g.ns.Score.Upgrade(new, { thing({}, { link = "old" }) }, { source = "pawn", weights = {}, useEffects = false }, ctx)
    assertEqual(got.kind, "same")
end)

test("use_effect_score: points by Pawn's names, one name for what counts for every attack", function()
    local function names(client, points)
        local out = {}
        for name, n in pairs(open({}, nil, client).ns.Score.ForPawn(points)) do out[#out + 1] = name .. "=" .. n end
        table.sort(out)
        return table.concat(out, " ")
    end
    assertEqual(names("forever", { attackPower = 10, rangedAttackPower = 10 }), "Ap=10")
    assertEqual(names("forever", { rangedAttackPower = 10 }), "Rap=10")
    assertEqual(names("forever", { spellDamage = 7, healing = 7, stamina = 2 }), "SpellPower=7 Stamina=2")
    assertEqual(names("forever", { hit = 7, rangedHit = 7, spellHit = 7 }), "HitRating=7")
    assertEqual(names("retail", { haste = 7 }), "HasteRating=7", "red under: Retail has no spell haste of its own")
    assertEqual(names("retail", { crit = 3, versatility = 2 }), "CritRating=3 Versatility=2")
end)

-- ── On the tooltip ────────────────────────────────────────────────────────────────────────────

local HUNTER = { class = "HUNTER" }
local function hunter() return { class = HUNTER.class, links = { [5] = "old" } } end

test("use_effect_tooltip: its line says what it gives while it is up, and the block how often", function()
    local g = open({ new = { stats = { [INT] = 5 }, lines = { { AP, USE } }, spell = 1 }, old = { stats = { [INT] = 5 } } }, hunter())
    local text, lines = hover(g, "new")
    assertEqual(lines[2], AP, "a line that prints the result itself says all there is to say")
    has(text, "On use, 17% of the time: +280")
    hasNot(text, "Not counted")
    hasNot(text, "You lose on use")
    hasNot(text, "No change in the stats you show\n")
end)

test("summary_use_row: a use effect's own stat is bright on its row, and the row's other words are as they were", function()
    local g = open({ new = { stats = { [INT] = 5 }, lines = { { AP, USE } }, spell = 1 }, old = { stats = { [INT] = 5 } } }, hunter())
    hover(g, "new")
    local raw = table.concat(g.tips.texts(g.tip), "\n")
    local name = g.ns.StatColors.Code("rangedAttackPower", true) .. "RAP|r"
    -- red under: the effect left out of what the item prints
    assertTrue(raw:find("On use, 17%% of the time: |c%x+%+280|r " .. name) ~= nil, raw)
end)

test("use_effect_tooltip: the trinket of the first smoke round, by the data as it ships", function()
    local g = open({ fang = { lines = { { FANG_LINE, USE } }, spell = FANG }, old = {} }, { class = "HUNTER", links = { [5] = "old" }, data = true })
    g.ns.db.profile.summary.uncounted = true
    local text, lines = hover(g, "fang")
    assertTrue(lines[2]:sub(1, #FANG_LINE) == FANG_LINE and lines[2]:find("+", 1, true) ~= nil, lines[2])
    has(text, "On use, 10% of the time: +")
    hasNot(text, "None of the stats")
end)

test("use_effect_tooltip: what comes off is a loss, by its slot when there are two", function()
    local stock = { new = { stats = { [INT] = 5 }, loc = "INVTYPE_TRINKET" }, one = { stats = { [INT] = 4 }, loc = "INVTYPE_TRINKET" },
                    two = { loc = "INVTYPE_TRINKET", lines = { { AP, USE } }, spell = 1 } }
    local g = open(stock, { class = "HUNTER", links = { [13] = "one", [14] = "two" } })
    has(hover(g, "new"), "You lose on use (Trinket 2), 17% of the time: -280")
    g.who.links = { [13] = "two", [14] = "two" }
    stock.new.loc, stock.two.loc = "INVTYPE_CHEST", "INVTYPE_CHEST"
    g = open(stock, { class = "HUNTER", links = { [5] = "two" } })
    has(hover(g, "new"), "You lose on use, 17% of the time: -280")
end)

test("use_effect_tooltip: a loss is said when there is nothing else to say", function()
    local g = open({ new = {}, old = { lines = { { AP, USE } }, spell = 1 } }, hunter())
    g.ns.db.profile.upgrade.source = "off"
    has(hover(g, "new"), "You lose on use, 17% of the time: -280")
end)

test("use_effect_tooltip: the item you wear keeps its line, and one you show nothing of adds none", function()
    local g = open({ old = { lines = { { AP, USE } }, spell = 1 } }, hunter())
    g.ns.db.profile.summary.worn = true
    has(hover(g, "old"), "On use, 17% of the time: +280")
    g = open({ new = { stats = { [INT] = 5 }, lines = { { AP, USE } }, spell = 1 }, old = {} }, { class = "MAGE", links = { [5] = "old" } })
    hasNot(hover(g, "new"), "On use")
end)
