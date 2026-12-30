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
        m.C_Item.GetItemSpell = function() if item.use then return "Name", item.use end end
        if item.spells then
            m.C_Spell = { GetSpellDescription = function(id) return item.spells[id] end,
                          RequestLoadSpellData = function(id) item.asked = item.asked or {}; item.asked[id] = true end }
        end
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

local function enchant(text) return { text, TYPES.ItemEnchantmentPermanent } end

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
        lines = { "+13 Intellect", "Equip: Increases spell power by 27.", "Equip: Improves your chance to hit by 0.8%.",
                  "+5 Stamina" },
    })
    -- red under: the lines added to GetItemStats; or the percentage kept beside its own rating
    assertEqual(stats(item), "healing=27 hit=8 intellect=13 rangedHit=8 spellDamage=27 spellHit=8 stamina=5")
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
    -- red under: GetItemStats' number alone, which leaves the enchant out
    local hit = read("forever", { stats = { ITEM_MOD_HIT_RATING_SHORT = 16 },
        lines = { "Equip: Improves your chance to hit by 1.6%.", enchant("+10 Hit") } })
    assertEqual(stats(hit), "hit=26 rangedHit=26 spellHit=26")
    assertEqual(uncounted(hit), "")
    -- The same amount twice is still two sources.
    hit = read("forever", { stats = { ITEM_MOD_HIT_RATING_SHORT = 10 },
        lines = { "Equip: Improves your chance to hit by 1.0%.", enchant("+10 Hit") } })
    assertEqual(stats(hit), "hit=20 rangedHit=20 spellHit=20")
    local spell = read("forever", { stats = { ITEM_MOD_HIT_SPELL_RATING_SHORT = 16 },
        lines = { "Equip: Increases your spell hit rating by 16.", enchant("+8 Hit (Spell)") } })
    assertEqual(stats(spell), "spellHit=24")
    assertEqual(uncounted(spell), "", "red under: the line listed although its 16 is counted")
end)

test("reader: a percentage that repeats a rating is dropped, and an enchant's own is not", function()
    local item = read("forever", { stats = { ITEM_MOD_HIT_RATING_SHORT = 16 }, lines = {
        "Equip: Improves your chance to hit by 1.6%.",
        { "Equip: Improves your chance to hit by 1.0%.", TYPES.ItemEnchantmentPermanent } } })
    assertEqual(stats(item), "hit=16 hitPercent=1 rangedHit=16 spellHit=16")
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

test("reader_use_effect_left_over: a second use effect and a grayed one are listed as not counted", function()
    local first, second = "Use: Increases attack power by 280 for 20 sec. (2 Min Cooldown)", "Use: Increases attack power by 90 for 20 sec."
    local function readUse(...)
        local Reader, _, _, ns = reader("forever", { use = 1, stats = {}, lines = { ... } })
        ns.UseEffects = { forever = { [1] = "20 120 attackPower" } }
        return Reader.Read(VEST)
    end
    local item = readUse({ first, TYPES.ItemSpellTriggerOnUse }, { second, TYPES.ItemSpellTriggerOnUse })
    assertEqual(item.use and item.use.stats.attackPower, 280, "the first is the one that counts")
    -- red under: a readUse that answers true once it has one, so nobody lists the next
    assertEqual(uncounted(item), "use: " .. second)
    item = readUse({ first, TYPES.ItemSpellTriggerOnUse, nil, GRAY })
    assertEqual(item.use, nil, "it does nothing for you")
    -- red under: a readUse that answers true for a grayed line
    assertEqual(uncounted(item), "use: " .. first)
end)

test("reader_gray_exactly: only a line in a dark gray is off, not one in a color near it", function()
    local function gives(r, g, b)
        return stats(read("forever", { lines = { { "+5 Stamina", 0, nil, { r = r, g = g, b = b } } } }))
    end
    assertEqual(gives(0.5, 0.5, 0.5), "")
    -- red under: an isGray that leaves out one of its three questions
    assertEqual(gives(0.5, 0.5, 0.1), "stamina=5", "olive")
    assertEqual(gives(0.1, 0.5, 0.5), "stamina=5", "teal")
    assertEqual(gives(0.8, 0.8, 0.8), "stamina=5", "too light: words the client writes in a pale gray")
end)

-- ── Items off the probe of 2026-12-30 (WoW Forever), stats and lines as the client gave them ──────

test("reader_enchant_two_stats: an enchant that names two stats counts both, beside the item's own", function()
    local gloves = {
        info = { "INVTYPE_HAND", 4, 3 },
        stats = { ITEM_MOD_AGILITY_SHORT = 5, ITEM_MOD_ATTACK_POWER_SHORT = 12, ITEM_MOD_STAMINA_SHORT = 11, RESISTANCE0_NAME = 162 },
        lines = { "162 Armor", "+5 Agility", "+11 Stamina", { "Equip: +12 Attack Power.", TYPES.ItemSpellTriggerOnEquip },
                  enchant("Enchanted: Stamina +4 and Armor +32"), "Durability 35 / 35",
                  "Equipment Sets: |cFFFFFFFFBase|r" },
    }
    local item = read("forever", gloves)
    -- red under: stamina=11 and armor=162, with the enchant listed as unknown
    assertEqual(stats(item), "agility=5 armor=194 attackPower=12 rangedAttackPower=12 stamina=15")
    assertEqual(uncounted(item), "")
end)

test("reader: an enchant's stat may stand before or after its amount, alone or with others", function()
    local function gives(text, lang) return stats(read("forever", { lines = { enchant(text) } }, lang)) end
    assertEqual(gives("Enchanted: Agility +7"), "agility=7")
    assertEqual(gives("Enchanted: +3 Agility / +3 Stamina"), "agility=3 stamina=3")
    assertEqual(gives("Enchanted: Stamina +10/Intellect +5/Fire Resistance +8"), "fireResist=8 intellect=5 stamina=10")
    assertEqual(gives("Enchanted: Stamina -4 and Armor +1,032"), "armor=1032 stamina=-4")
    assertEqual(gives("Verzaubert: Ausdauer +4 und Rüstung +32", "deDE"), "armor=32 stamina=4")
    assertEqual(gives("마법부여: 체력 +4 / 방어도 +32", "koKR"), "armor=32 stamina=4")
    assertEqual(gives("Чары: +4 к выносливости и +32 к броне", "ruRU"), "armor=32 stamina=4")
    assertEqual(gives("附魔：耐力 +4，护甲 +32", "zhCN"), "armor=32 stamina=4")
end)

test("reader: a gem that names two of Retail's stats counts both", function()
    local item = read("retail", { stats = { ITEM_MOD_STAMINA_SHORT = 100 },
        lines = { "+100 Stamina", { "+20 Critical Strike and +5 Stamina", TYPES.GemSocketEnchantment } } })
    assertEqual(stats(item), "crit=20 stamina=105")
end)

-- The gem and enchant lines of the level 90 hunter `/rtm probe` read on Retail 12.1.7, 2026-12-30.
test("reader_retail_gems: a gem's two ratings, one amount for either attribute, and the primary stat", function()
    local more = { SPEC_FRAME_PRIMARY_STAT = "Primary Stat: %s", ITEM_MOD_MASTERY_RATING_SHORT = "Mastery", ITEM_MOD_STRENGTH_SHORT = "Strength" }
    local before = {}
    for name, text in pairs(more) do before[name], STRINGS.enUS[name] = STRINGS.enUS[name] or false, text end
    local ring = read("retail", { stats = { ITEM_MOD_MASTERY_RATING_SHORT = 272 },
        lines = { "+272 Mastery", { "|cffffffff+16 Mastery & +7 Critical Strike|r", TYPES.GemSocket } } })
    -- red under: no mark for "&", so the gem listed as not counted. The sheet's 1038 mastery has both rings' 16.
    assertEqual(stats(ring), "crit=7 mastery=288")
    assertEqual(uncounted(ring), "")
    local legs = read("retail", { stats = { ITEM_MOD_AGILITY_SHORT = 189 }, lines = { "+189 Agility",
        { "Enchanted: +41 Agility/Strength & +115 Stamina |A:Professions-ChatIcon-Quality-12-Tier2:20:20|a", TYPES.ItemEnchantmentPermanent } } })
    assertEqual(stats(legs), "agility=230 stamina=115 strength=41")
    local neck = read("retail", { lines = { { "|cffffffff+32 Primary Stat|r", TYPES.GemSocket } } })
    assertEqual(stats(neck), "agility=32 intellect=32 strength=32", "yours alone counts (test_converter)")
    -- An amount is not lent to words that are no stat, and never on WoW Forever, where every attribute counts.
    local runner = read("retail", { lines = { enchant("Enchanted: +20 Agility & Minor Speed Increase") } })
    assertEqual(stats(runner), "")
    assertEqual(stats(read("forever", { lines = { enchant("+41 Agility/Strength") } })), "")
    -- The words before the colon in Korean, whose first letter shares a byte with the wide colon, and in French.
    for heading, line in pairs({ ["주 능력치: %s"] = "+32 주 능력치", ["Stat. principale\194\160: %s"] = "+32 Stat. principale",
        ["Caract. principale\226\128\175: %s"] = "+32 Caract. principale",
        ["主要属性：%s"] = "+32 主要属性" }) do
        STRINGS.enUS.SPEC_FRAME_PRIMARY_STAT = heading
        assertEqual(stats(read("retail", { lines = { { line, TYPES.GemSocket } } })), "agility=32 intellect=32 strength=32", line)
    end
    assertEqual(stats(read("retail", { lines = { enchant("+5 Agility |r& +3 Intellect") } })), "agility=5 intellect=3")
    for name, text in pairs(before) do STRINGS.enUS[name] = text or nil end
end)

test("reader: an enchant with a part nobody can name is listed whole and never half counted", function()
    for _, text in ipairs({ "Enchanted: Stamina +4 and Mystery +32", "Enchanted: Stamina and Armor +5", "Enchanted: Block +2%",
                            "Enchanted: Stamina +10/Healing Spells +24", "Enchanted: Stamina +4 plus Armor +32" }) do
        local item = read("forever", { lines = { enchant(text) } })
        assertEqual(stats(item), "", text)
        assertEqual(uncounted(item), "unknown: " .. text)
    end
    -- The Korean enchant is worth 15 block value, in the words the client has for block chance.
    assertEqual(stats(read("forever", { lines = { enchant("마법부여: 체력 +20/방패 막기 +15") } }, "koKR")), "")
    -- German has one word for block chance and block value.
    local item = read("forever", { lines = { enchant("Verzaubert: Ausdauer +4 und Blocken +5") } }, "deDE")
    assertEqual(stats(item), "")
    assertEqual(#item.uncounted, 1)
end)

local WORDINGS = {                               -- the client's own descriptions of the spells the catalog names
    [22780] = "Improves your chance to hit with ranged weapons by 3.0%.",
    [23727] = "Improves your chance to hit with spells by 1.0%.",
    [9132] = "Improves your chance to get a critical strike with ranged weapons by 1.0%.",
    [7597] = "Improves your chance to get a critical strike with melee attacks by 1.0%.",
    [1318954] = "Improves your chance to get a Critical Strike with Melee and Ranged attacks by 1.0%.",
    [18384] = "Improves your chance to get a critical strike with spells by 1.0%.",
}

local function sash()
    return {
        info = { "INVTYPE_WAIST", 4, 3 }, spells = WORDINGS,
        stats = { ITEM_MOD_AGILITY_SHORT = 15, ITEM_MOD_INTELLECT_SHORT = 6, ITEM_MOD_STAMINA_SHORT = 14, RESISTANCE0_NAME = 199 },
        lines = { "199 Armor", "+15 Agility", "+14 Stamina", "+6 Intellect",
                  { "Equip: Improves your chance to hit with ranged weapons by 1.0%.", TYPES.ItemSpellTriggerOnEquip },
                  "Durability 40 / 40" },
    }
end

test("reader_ranged_hit_percent: the percentage lines for one kind of attack are read by the client's words", function()
    local item = read("forever", sash())
    assertEqual(stats(item), "agility=15 armor=199 intellect=6 rangedHitPercent=1 stamina=14")
    assertEqual(uncounted(item), "")
    item = read("forever", { spells = WORDINGS, lines = {
        "Equip: Improves your chance to hit with spells by 1.0%.",
        "Equip: Improves your chance to get a critical strike with ranged weapons by 2.0%.",
        "Equip: Improves your chance to get a critical strike with melee attacks by 3.0%.",
        "Equip: Improves your chance to get a critical strike with melee and ranged attacks by 4.0%.",
        "Equip: Improves your chance to get a critical strike with spells by 5.0%.",
        "Equip: Improves your chance to hit with Off Hand attacks by 2.0%." } })
    assertEqual(stats(item), "meleeCritPercent=3 physicalCritPercent=4 rangedCritPercent=2 spellCritPercent=5 spellHitPercent=1")
    assertEqual(uncounted(item), "unknown: Equip: Improves your chance to hit with Off Hand attacks by 2.0%.")
end)

test("reader_plain_hit_is_spell_hit_too: plain hit and crit count for spells, one kind of attack's do not", function()
    local item = read("forever", { stats = { ITEM_MOD_HIT_RATING_SHORT = 16, ITEM_MOD_CRIT_RATING_SHORT = 14 } })
    assertEqual(stats(item), "crit=14 hit=16 rangedCrit=14 rangedHit=16 spellCrit=14 spellHit=16")
    item = read("forever", { stats = { ITEM_MOD_HIT_MELEE_RATING_SHORT = 1, ITEM_MOD_HIT_RANGED_RATING_SHORT = 2,
        ITEM_MOD_HIT_SPELL_RATING_SHORT = 3, ITEM_MOD_CRIT_MELEE_RATING_SHORT = 4, ITEM_MOD_CRIT_RANGED_RATING_SHORT = 5,
        ITEM_MOD_CRIT_SPELL_RATING_SHORT = 6 } })
    assertEqual(stats(item), "crit=4 hit=1 rangedCrit=5 rangedHit=2 spellCrit=6 spellHit=3")
    -- A plain rating told again as a percentage is one stat, and a spell percentage beside it is another.
    item = read("forever", { spells = WORDINGS, stats = { ITEM_MOD_HIT_RATING_SHORT = 16 }, lines = {
        "Equip: Improves your chance to hit by 1.6%.", "Equip: Improves your chance to hit with spells by 1.0%." } })
    assertEqual(stats(item), "hit=16 rangedHit=16 spellHit=16 spellHitPercent=1")
    assertEqual(stats(read("retail", { stats = { ITEM_MOD_CRIT_RATING_SHORT = 14 } })), "crit=14")
end)

test("reader: a ranged percentage stands beside a hit rating and repeats only a ranged one", function()
    local item = sash()
    item.stats.ITEM_MOD_HIT_RATING_SHORT = 16
    table.insert(item.lines, "Equip: Improves your chance to hit by 1.6%.")
    -- red under: the ranged 1% dropped as a second telling of the 16
    assertEqual(stats(read("forever", item)), "agility=15 armor=199 hit=16 intellect=6 rangedHit=16 rangedHitPercent=1 spellHit=16 stamina=14")
    item = sash()
    item.stats.ITEM_MOD_HIT_RANGED_RATING_SHORT = 10
    assertEqual(stats(read("forever", item)), "agility=15 armor=199 intellect=6 rangedHit=10 stamina=14")
end)

test("reader: a spell's words still on their way make a percentage line wait, but not for ever", function()
    local item = sash()
    item.spells = { [22780] = "" }
    local Reader = reader("forever", item)
    assertEqual(select(2, Reader.Read(VEST)), "pending")
    assertEqual(item.asked[22780], true, "and the client is asked for them")
    item.spells[22780] = WORDINGS[22780]
    assertEqual(Reader.Read(VEST).stats.rangedHitPercent, 1)
    item = sash()
    item.spells = { [22780] = "" }
    Reader = reader("forever", item)
    local got
    for _ = 1, 20 do got = got or Reader.Read(VEST) end
    assertEqual(uncounted(got), "unknown: Equip: Improves your chance to hit with ranged weapons by 1.0%.")
    -- An item without such a line never waits.
    table.remove(item.lines, 5)
    assertTrue(reader("forever", item).Read(VEST) ~= nil)
end)

test("reader: a resistance GetItemStats names twice is counted once", function()
    local item = read("forever", {
        info = { "INVTYPE_SHOULDER", 4, 2 },
        stats = { ITEM_MOD_AGILITY_SHORT = 15, ITEM_MOD_NATURE_RESISTANCE_SHORT = 10, ITEM_MOD_STAMINA_SHORT = 9,
                  RESISTANCE0_NAME = 111, RESISTANCE3_NAME = 10 },
        lines = { "111 Armor", "+15 Agility", "+9 Stamina", "+10 Nature Resistance", "Durability 60 / 60" },
    })
    assertEqual(stats(item), "agility=15 armor=111 natureResist=10 stamina=9")
    assertEqual(uncounted(item), "")
end)

test("reader: attack power against one kind of enemy is listed and is no attack power", function()
    local item = read("forever", {
        info = { "INVTYPE_2HWEAPON", 2, 6 },
        stats = { ITEM_MOD_AGILITY_SHORT = 26, ITEM_MOD_ATTACK_POWER_VS_BEAST_SHORT = 33,
                  ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 53.030303955078, ITEM_MOD_HIT_RATING_SHORT = 16 },
        lines = { { "140 - 210 Damage", 0, "Speed 3.30" }, "(53.0 damage per second)", "+26 Agility",
                  { "Equip: Improves your chance to hit by 1.6%.", TYPES.ItemSpellTriggerOnEquip },
                  { "Equip: +33 Attack Power against Beasts.", TYPES.ItemSpellTriggerOnEquip }, "Durability 100 / 100" },
    })
    assertEqual(stats(item), "agility=26 hit=16 rangedHit=16 spellHit=16 weaponDps=53.030303955078 weaponSpeed=3.3")
    assertEqual(uncounted(item), "unknown: Equip: +33 Attack Power against Beasts.")
end)

test("reader: armor printed on two lines and given as one number is that number", function()
    local item = read("forever", { info = { "INVTYPE_WRIST", 4, 2 },
        stats = { ITEM_MOD_SPELL_POWER_SHORT = 3, RESISTANCE0_NAME = 45 },
        lines = { "15 Armor", "+30 Armor",
                  "Equip: Increases damage and healing done by magical spells and effects by up to 3." } })
    assertEqual(stats(item), "armor=45 healing=3 spellDamage=3")
end)

test("reader: a rating the item prints as a percentage does not answer for another line's number", function()
    local lines = { "Equip: Improves your chance to hit by 1.6%.", "Equip: +16 Mystery." }
    local item = read("forever", { stats = { ITEM_MOD_HIT_RATING_SHORT = 16 }, lines = lines })
    assertEqual(uncounted(item), "unknown: Equip: +16 Mystery.")
    lines[2] = enchant("Enchanted: Mystery +16")
    item = read("forever", { stats = { ITEM_MOD_HIT_RATING_SHORT = 16 }, lines = lines })
    assertEqual(uncounted(item), "unknown: Enchanted: Mystery +16")
    -- GetItemStats leaves enchants out on this client, so its numbers are never an enchant's.
    item = read("forever", { stats = { ITEM_MOD_HIT_RATING_SHORT = 16 }, lines = { lines[2] } })
    assertEqual(uncounted(item), "unknown: Enchanted: Mystery +16")
end)

test("reader_pending: an item the client knows nothing of yet is pending, whatever it says of its stats", function()
    for _, given in ipairs({ {}, false }) do
        local item = { stats = given or nil, lines = {}, name = "Retrieving item information" }
        local got, why = reader("forever", item).Read(VEST)
        assertEqual(got, nil)
        assertEqual(why, "pending")
        item.unloaded = true
        assertEqual(select(2, reader("forever", item).Read(VEST)), "pending")
    end
end)

test("reader: the client's words learned in steps are the ones learned at once, and a read halfway has them all", function()
    local whole = stats(read("forever", vest()))
    for _, before in ipairs({ 1, 3, 1000 }) do
        local Reader, _, _, ns = reader("forever", vest())
        local steps, done = 0, false
        while not done and steps < before do steps, done = steps + 1, ns.LineText.Step() end
        assertEqual(done, before == 1000)
        assertEqual(stats((Reader.Read(VEST))), whole, "after " .. steps)
        assertTrue(ns.LineText.Step(), "nothing is left to learn")
        -- red under: the whole table learned in one frame
        if done then assertTrue(steps > 5, steps .. " steps") end
    end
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

test("reader_idle_stat: a stat the client grays is not yours, though GetItemStats counts it", function()
    -- Fel-Etched Glaive on a demon hunter whose main attribute is Agility, as `/rtm probe` saved it on Retail 12.1.7.
    local item = read("retail", { info = { "INVTYPE_WEAPON", 2, 9 },
        stats = { ITEM_MOD_AGILITY_SHORT = 1, ITEM_MOD_INTELLECT_SHORT = 4, ITEM_MOD_STAMINA_SHORT = 1, ITEM_MOD_HASTE_RATING_SHORT = 1 },
        lines = { "+1 Stamina", "+1 Agility", "+1 Haste", { "+5 Intellect", TYPES.DisabledLine, nil, GRAY } } })
    assertEqual(stats(item), "agility=1 haste=1 stamina=1", "red under: GetItemStats' Intellect taken at its word")
    assertEqual(#item.uncounted, 0)
    -- An enchant of that stat is one more line, and counts by itself.
    item = read("retail", { stats = { ITEM_MOD_INTELLECT_SHORT = 4 },
        lines = { { "+5 Intellect", TYPES.DisabledLine, nil, GRAY }, enchant("+3 Intellect") } })
    assertEqual(stats(item), "intellect=3")
end)

test("reader_idle_stat: the same glaive for Devourer, whose main attribute is Intellect", function()
    local function glaive(more)
        local lines = { "+1 Stamina", { "+1 Agility", TYPES.DisabledLine, nil, GRAY }, "+5 Intellect" }
        lines[#lines + 1] = more
        return stats(read("retail", { info = { "INVTYPE_WEAPON", 2, 9 }, lines = lines,
            stats = { ITEM_MOD_AGILITY_SHORT = 1, ITEM_MOD_INTELLECT_SHORT = 4, ITEM_MOD_STAMINA_SHORT = 1 } }))
    end
    assertEqual(glaive(), "intellect=5 stamina=1", "red under: the client's 4 beside a line that says 5")
    assertEqual(glaive(enchant("+3 Intellect")), "intellect=8 stamina=1")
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
    -- red under: an isRed that leaves out one of its three questions
    assertEqual(barred(0, 0.5, 0.125, 0.125), nil, "a dark red")
    assertEqual(barred(0, 1, 0.5, 0.125), nil, "orange")
    assertEqual(barred(0, 1, 0.125, 0.5), nil, "pink")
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

test("reader: an effect whose words never come is listed as not counted in the end", function()
    local item = { stats = {}, lines = { "+7 Stamina", { "Equip:", TYPES.ItemSpellTriggerOnEquip } } }
    local R, _, m = reader("forever", item)
    m.__now = 100
    for _ = 1, 50 do
        local got, why = R.Read(VEST)
        -- red under: a wait that counts reads, which a bag's fills use up in two seconds
        assertTrue(got == nil and why == "pending", tostring(why))
    end
    m.__now = 103
    local got = R.Read(VEST)
    -- red under: a line with no words that makes the item pending each time it is read
    assertEqual(stats(got), "stamina=7")
    assertEqual(#got.uncounted, 1)
    assertTrue(got.wordless)
end)
