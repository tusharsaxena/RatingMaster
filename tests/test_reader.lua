-- tests/test_reader.lua — modules/Reader.lua over modules/LineText.lua and core/CompatStats.lua's item
-- reads: what an item gives, each stat once, and what could not be counted. Each case names its client, so
-- both are covered whichever profile this run loads.
local T = _G.RTM_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue
local Client = dofile("tests/_kit/mock_client.lua")
local STRINGS = dofile("tests/fixture_item_strings.lua")

local VEST = "|cff0070dd|Hitem:19682::::::::60:::::|h[Bloodvine Vest]|h|r"
local TYPES = { None = 0, GemSocket = 3, ItemEnchantmentPermanent = 15, ItemName = 22, GemSocketEnchantment = 30,
                FlavorText = 37, DisabledLine = 42, ItemSpellTriggerOnUse = 44, ItemSpellTriggerOnEquip = 45,
                ItemSpellTriggerOnProc = 46 }
local GRAY = { r = 0.5, g = 0.5, b = 0.5 }

-- An addon on `client` whose one item has these stats and tooltip lines. A line is a string, or
-- { text, type, right, color }. `item.info` replaces GetItemInfo's equip location, class and subclass.
local function reader(client, item, lang)
    local asked = {}
    local ns, m = T.newAddon{ mock = function(m)
        for name, text in pairs(STRINGS[lang or "enUS"]) do m[name] = text end
        m._G = setmetatable({}, { __index = function(_, k)
            local v = rawget(m, k)
            if v ~= nil then return v end
            return _G[k]
        end, __newindex = function(_, k, v) _G[k] = v end })
        m.Enum = m.Enum or {}
        m.Enum.TooltipDataLineType = TYPES
        m.C_Item = {
            GetItemStats = function(link) asked[#asked + 1] = link; return item.stats end,
            GetItemInfo = function(link)
                asked[#asked + 1] = link
                if item.unloaded then return nil end
                local info = item.info or { "INVTYPE_ROBE", 4, 1 }
                return "Vest", link, 3, 65, 60, "Armor", "Cloth", 1, info[1], 1, 1, info[2], info[3], 1, 0, item.set
            end,
        }
        m.C_TooltipInfo = { GetHyperlink = function(link)
            asked[#asked + 1] = link
            if not item.lines then return nil end
            local lines = { { type = TYPES.ItemName, leftText = item.name or "Vest" } }
            for _, line in ipairs(item.lines) do
                if type(line) ~= "table" or T.isSecret(line) then line = { line } end
                lines[#lines + 1] = { leftText = line[1], type = line[2] or 0, rightText = line[3], leftColor = line[4] }
            end
            return { type = 0, lines = lines }
        end }
    end }
    Client.apply(m, client)
    return ns.Reader, asked, m, ns
end

local function read(client, item, lang) return (reader(client, item, lang).Read(VEST)) end

local function stats(item)
    local out = {}
    for key, value in pairs(item.stats) do out[#out + 1] = key .. "=" .. value end
    table.sort(out)
    return table.concat(out, " ")
end

local function uncounted(item)
    local out = {}
    for i, row in ipairs(item.uncounted) do out[i] = row.kind .. ": " .. row.text end
    return table.concat(out, " / ")
end

-- The Bloodvine Vest of the design's mockup. GetItemStats is given what the design assumes it answers; the
-- spell damage and healing are left to the line. The spell hit sentence is in no client string.
local function vest()
    return {
        stats = { ITEM_MOD_INTELLECT_SHORT = 13, RESISTANCE0_NAME = 92, ITEM_MOD_HIT_SPELL_RATING_SHORT = 16 },
        set = 421,
        lines = {
            "Soulbound", { "Chest", 21, "Cloth" }, "92 Armor", "+13 Intellect", "Durability 80 / 80", "Requires Level 60",
            { "Equip: Increases your spell hit rating by 16.", TYPES.ItemSpellTriggerOnEquip },
            { "Equip: Increases damage and healing done by magical spells and effects by up to 27.",
              TYPES.ItemSpellTriggerOnEquip },
            " ", "Bloodvine Garb (0/3)", { "  Bloodvine Leggings", 0, nil, GRAY },
            { "(3) Set: Increases your spell critical strike rating by 28.", 0, nil, GRAY },
        },
    }
end

test("reader_vest: the design's vest reads as printed, with its set bonus not counted", function()
    local item = read("forever", vest())
    assertEqual(stats(item), "armor=92 healing=27 intellect=13 spellDamage=27 spellHit=16")
    -- red under: the spell hit line reported too, although GetItemStats already counted its 16
    assertEqual(uncounted(item), "set: (3) Set: Increases your spell critical strike rating by 28.")
    assertEqual(item.uncounted[1].active, false)
    assertEqual(item.equipLoc, "INVTYPE_ROBE")
    assertEqual(item.classID, 4)
    assertEqual(item.subClassID, 1)
    assertEqual(item.set.id, 421)
    assertEqual(item.set.name, "Bloodvine Garb")
    assertEqual(item.set.worn, 0)
    assertEqual(item.set.total, 3)
end)

test("reader_no_double_count: a stat both sources give is counted once", function()
    local item = read("forever", {
        stats = { ITEM_MOD_INTELLECT_SHORT = 13, ITEM_MOD_SPELL_POWER_SHORT = 27, ITEM_MOD_HIT_RATING_SHORT = 8 },
        lines = { "+13 Intellect", "Equip: Increases spell power by 27.", "Equip: Improves your chance to hit by 1.0%.",
                  "+5 Stamina" },
    })
    -- red under: the lines added to GetItemStats; or the percentage kept beside its own rating
    assertEqual(stats(item), "healing=27 hit=8 intellect=13 rangedHit=8 spellDamage=27 stamina=5")
    assertEqual(uncounted(item), "")
end)

test("reader: two GetItemStats keys for one amount are one amount when the line says so", function()
    local twice = { ITEM_MOD_SPELL_POWER_SHORT = 27, ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = 27 }
    local one = read("forever", { stats = twice, lines = { "+27 Spell Power" } })
    assertEqual(one.stats.spellDamage, 27)
    -- red under: always taking the larger, which loses a real second bonus
    assertEqual(read("forever", { stats = twice, lines = {} }).stats.spellDamage, 54)
end)

test("reader: an enchant is counted once, whether or not GetItemStats includes it", function()
    local lines = { "+13 Intellect", { "+5 Intellect", TYPES.ItemEnchantmentPermanent } }
    local without = read("forever", { stats = { ITEM_MOD_INTELLECT_SHORT = 13 }, lines = lines })
    local with = read("forever", { stats = { ITEM_MOD_INTELLECT_SHORT = 18 }, lines = lines })
    local none = read("forever", { lines = lines })
    assertEqual(without.stats.intellect, 18)
    assertEqual(with.stats.intellect, 18)
    assertEqual(none.stats.intellect, 18, "GetItemStats answers nothing")
    local wrapped = read("retail", { stats = { ITEM_MOD_STAMINA_SHORT = 1689 },
        lines = { "+1,689 Stamina", { "Enchanted: +20 Stamina |A:quality:0:0|a", TYPES.ItemEnchantmentPermanent } } })
    assertEqual(wrapped.stats.stamina, 1709)
end)

test("reader: an enchant adds to a stat whose own line is a percentage or in words of its own", function()
    local function enchant(text) return { text, TYPES.ItemEnchantmentPermanent } end
    -- red under: GetItemStats' number alone, which leaves the enchant out
    local hit = read("forever", { stats = { ITEM_MOD_HIT_RATING_SHORT = 16 },
        lines = { "Equip: Improves your chance to hit by 1.6%.", enchant("+10 Hit") } })
    assertEqual(stats(hit), "hit=26 rangedHit=26")
    assertEqual(uncounted(hit), "")
    -- The same amount twice is still two sources.
    hit = read("forever", { stats = { ITEM_MOD_HIT_RATING_SHORT = 10 },
        lines = { "Equip: Improves your chance to hit by 1.0%.", enchant("+10 Hit") } })
    assertEqual(stats(hit), "hit=20 rangedHit=20")
    local spell = read("forever", { stats = { ITEM_MOD_HIT_SPELL_RATING_SHORT = 16 },
        lines = { "Equip: Increases your spell hit rating by 16.", enchant("+8 Hit (Spell)") } })
    assertEqual(stats(spell), "spellHit=24")
    assertEqual(uncounted(spell), "", "red under: the line listed although its 16 is counted")
end)

test("reader: a percentage that repeats a rating is dropped, and an enchant's own is not", function()
    local item = read("forever", { stats = { ITEM_MOD_HIT_RATING_SHORT = 16 }, lines = {
        "Equip: Improves your chance to hit by 1.6%.",
        { "Equip: Improves your chance to hit by 1.0%.", TYPES.ItemEnchantmentPermanent } } })
    assertEqual(stats(item), "hit=16 hitPercent=1 rangedHit=16")
end)

test("reader_uses_full_link: every client read gets the link whole, never the item id", function()
    local link = "|cff1eff00|Hitem:15228:0:0:0:0:0:1998:1234:60:0:0:1:28|h[Suffixed Vest]|h|r"
    local Reader, asked = reader("forever", { stats = {}, lines = { "+7 Stamina" } })
    local item = Reader.Read(link)
    assertEqual(item.link, link)
    assertEqual(item.stats.stamina, 7)
    assertEqual(#asked, 3)
    for i, got in ipairs(asked) do assertEqual(got, link, "read " .. i) end
end)

test("reader_pending: an item the client has not got yet answers pending, and reads once it has", function()
    local item = vest()
    item.unloaded = true
    local Reader = reader("forever", item)
    local got, why = Reader.Read(VEST)
    assertEqual(got, nil)
    assertEqual(why, "pending")
    item.unloaded = nil
    local lines = item.lines
    item.lines, item.name = {}, "Retrieving item information"
    assertEqual(select(2, Reader.Read(VEST)), "pending", "the tooltip is still being fetched")
    item.lines, item.name = { "+13 Intellect", { "Equip: ", TYPES.ItemSpellTriggerOnEquip } }, nil
    assertEqual(select(2, Reader.Read(VEST)), "pending", "an effect's words are still being fetched")
    item.lines = lines
    assertEqual(Reader.Read(VEST).stats.intellect, 13)
end)

test("reader_use_effect_uncounted: use, proc and unknown effects are listed and never counted", function()
    local item = read("forever", { stats = { ITEM_MOD_STAMINA_SHORT = 10 }, lines = {
        "+10 Stamina",
        { "Use: Increases spell power by 100. (2 Min Cooldown)", TYPES.ItemSpellTriggerOnUse },
        "Chance on hit: Restores 40 mana per 5 sec.",
        "Equip: +45 Attack Power against Undead.",
        { "Fiery Weapon", TYPES.ItemEnchantmentPermanent },
        "Set: +20 Stamina.",
        "+3 Mystery",
        "Socket Bonus: something",
        { "\"A quiet word.\"", TYPES.FlavorText },
    } })
    assertEqual(stats(item), "stamina=10")
    assertEqual(uncounted(item), "use: Use: Increases spell power by 100. (2 Min Cooldown)"
        .. " / proc: Chance on hit: Restores 40 mana per 5 sec. / set: Set: +20 Stamina."
        .. " / unknown: Equip: +45 Attack Power against Undead. / unknown: Fiery Weapon / unknown: +3 Mystery"
        .. " / unknown: Socket Bonus: something")
    assertEqual(item.uncounted[3].active, true, "a bonus you have now")
end)

test("reader_localized_strings: a German client reads the same item from its own words", function()
    local item = read("forever", { lines = {
        "1.092 Rüstung", "+13 Intelligenz", "+10 Feuerwiderstand",
        "Anlegen: Erhöht durch magische Zauber und Effekte verursachten Schaden und Heilung um bis zu 27.",
        "Anlegen: Erhöht den Zaubertrefferwert um 16.",
        "Anlegen: Verbessert Eure Trefferchance um 1.0%.",
        "Benutzen: Heilt 100.",
        "(3) Set: Etwas.",
    } }, "deDE")
    assertEqual(stats(item), "armor=1092 fireResist=10 healing=27 hitPercent=1 intellect=13 spellDamage=27 spellHit=16")
    assertEqual(uncounted(item), "use: Benutzen: Heilt 100. / set: (3) Set: Etwas.")
end)

test("reader: words one language uses for two stats are not guessed between", function()
    -- German has one word for block chance and block value.
    local item = read("forever", { lines = { "+12 Blocken" } }, "deDE")
    assertEqual(stats(item), "")
    assertEqual(uncounted(item), "unknown: +12 Blocken")
    item = read("forever", { stats = { ITEM_MOD_BLOCK_VALUE_SHORT = 12 }, lines = { "+12 Blocken" } }, "deDE")
    assertEqual(stats(item), "blockValue=12")
    assertEqual(uncounted(item), "", "GetItemStats says which")
end)

test("reader: a weapon's damage per second and speed, and none of its extra damage twice", function()
    local item = read("forever", { info = { "INVTYPE_WEAPON", 2, 15 }, stats = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 41.34 },
        lines = { { "55 - 104 Damage", 0, "Speed 1.80" }, "+1 - 5 Fire Damage", "(41.3 damage per second)",
                  "Equip: Increased Daggers +5." } })
    assertEqual(stats(item), "skillDaggers=5 weaponDps=41.34 weaponSpeed=1.8")
    assertEqual(uncounted(item), "")
end)

test("reader: healing and damage on one line, a loss, all resistances and a number in the sentence", function()
    local item = read("forever", { lines = {
        "Equip: Increases healing done by up to 44 and damage done by up to 15 for all magical spells and effects.",
        "Equip: Reduces Mana Regen by 4 Mana per 5 sec.", "-3 Stamina", "+8 to All Resistances", "28 Block",
    } })
    assertEqual(stats(item), "arcaneResist=8 blockValue=28 fireResist=8 frostResist=8 healing=44 manaRegen=-4 "
        .. "natureResist=8 shadowResist=8 spellDamage=15 stamina=-3")
    assertEqual(uncounted(item), "")
end)

test("reader: Retail reads its own stats, and a grayed line of another specialization is not yours", function()
    local item = read("retail", { stats = { ITEM_MOD_STAMINA_SHORT = 1689, ITEM_MOD_CRIT_RATING_SHORT = 86 }, lines = {
        "+1,689 Stamina", { "+124 Intellect", 0, nil, GRAY }, "+86 Critical Strike", "+20 Leech",
    } })
    assertEqual(stats(item), "crit=86 leech=20 stamina=1689")
    assertEqual(uncounted(item), "")
end)

test("reader: a secret anywhere in the item stops the read without raising", function()
    local item = { stats = { ITEM_MOD_STAMINA_SHORT = 5 }, lines = { "+5 Stamina", T.secret("+13 Intellect") } }
    local Reader, _, m = reader("retail", item)
    local restore = T.installSecretValue(m)
    local ok, got, why = pcall(Reader.Read, VEST)
    local okLink, noLink, whyLink = pcall(Reader.Read, T.secret(VEST))
    item.lines, item.stats = { "+5 Stamina" }, { ITEM_MOD_STAMINA_SHORT = T.secret(5) }
    local okStat, fromLine = pcall(Reader.Read, VEST)
    restore()
    assertTrue(ok, tostring(got))
    -- red under: the readable half shown as the whole
    assertEqual(got, nil)
    assertEqual(why, "secret")
    assertTrue(okLink, tostring(noLink))
    assertEqual(whyLink, "secret")
    assertTrue(okStat, tostring(fromLine))
    assertEqual(fromLine.stats.stamina, 5, "a secret GetItemStats amount falls back to the printed line")
end)

test("reader: an item made for other classes is barred, and one for yours is not", function()
    local Reader, _, m = reader("forever", { stats = { ITEM_MOD_STAMINA_SHORT = 5 }, lines = { "+5 Stamina" } })
    m.Enum.TooltipDataUsageRequirementType = { RaceClass = 0, Level = 5 }
    local real, line = m.C_TooltipInfo.GetHyperlink, nil
    m.C_TooltipInfo.GetHyperlink = function(link)
        local data = real(link)
        table.insert(data.lines, line)
        return data
    end
    local function barred(requirement, r, g, b)
        line = { type = 43, leftText = "Classes: Warlock", requirementType = requirement, leftColor = { r = r, g = g, b = b } }
        return Reader.Read(VEST).barred
    end
    assertEqual(barred(0, 1, 0.125, 0.125), true)
    assertEqual(barred(0, 1, 1, 1), nil, "it names your class")
    assertEqual(barred(5, 1, 0.125, 0.125), nil, "a level you will reach")
end)

test("reader: what is not gear, and a client without the reads, answer nothing", function()
    -- Gear the client says nothing about yet is worth asking about again.
    assertEqual(select(2, reader("forever", {}).Read(VEST)), "pending")
    assertEqual(read("forever", { info = { "INVTYPE_BAG", 1, 0 }, stats = {}, lines = {} }), nil)
    assertEqual(read("forever", { info = { "", 0, 1 }, stats = {}, lines = {} }), nil)
    local Reader, _, m = reader("forever", vest())
    m.C_Item, m.C_TooltipInfo = {}, nil
    local ok, got = pcall(Reader.Read, VEST)
    assertTrue(ok, tostring(got))
    assertEqual(got, nil)
    assertEqual(Reader.Read(nil), nil)
end)
