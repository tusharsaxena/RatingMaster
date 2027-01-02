-- tests/test_stat_colors.lua — the stat palette (defaults/StatPalette.lua) and what modules/StatColors.lua makes of a
-- stat and a line with it, on the client's own strings.
local T = _G.RTM_TEST
local NS = T.NS
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

test("palette_whole: every result of the catalog has one place in the palette, and nothing else does", function()
    local count = {}
    for _, family in ipairs(NS.StatPalette.FAMILIES) do
        assertTrue(type(family.label) == "string" and family.label ~= "", "a family has a name")
        for _, one in ipairs(family) do count[one[1]] = (count[one[1]] or 0) + 1 end
    end
    -- red under: a stat added to the catalog and not to the palette, or listed twice
    for _, row in ipairs(NS.Catalog.ROWS) do
        assertEqual(count[row.key], 1, row.key)
        count[row.key] = nil
    end
    assertEqual(next(count), nil)
end)

test("palette_defaults: the profile starts with the spec's colors", function()
    local c = NS.defaults.profile.colors
    local function hex(v) return ("%02X%02X%02X"):format(v[1] * 255 + 0.5, v[2] * 255 + 0.5, v[3] * 255 + 0.5) end
    -- red under: bright and dim mixed up, or a color read wrong
    assertEqual(hex(c.bright.intellect), "69CCF0")
    assertEqual(hex(c.dim.mana), "569CBD")
    assertEqual(hex(c.bright.spellDamage), "C77DFF")
    assertEqual(c.bright.intellect[4], 1)
    assertEqual(c.source, "ratingmaster")
    assertEqual(c.amounts, "signed")
    assertEqual(c.own and c.gives and c.summary, true)
    assertEqual(c.asked, false)
end)

test("live_stamp: every settings write moves the stamp, and the group is read by reference", function()
    local before = NS.Live.stamp
    -- red under: a hover that cannot tell that a color inside the group changed
    NS.ReadLive()
    assertEqual(NS.Live.stamp, before + 1)
    assertEqual(NS.Live.colors, NS.db.profile.colors)
end)

-- ── Where a name stands ───────────────────────────────────────────────────────────────────────

local Client = dofile("tests/_kit/mock_client.lua")
local STRINGS = dofile("tests/fixture_item_strings.lua")
local RESISTS = { "fireResist", "natureResist", "frostResist", "shadowResist", "arcaneResist" }

-- An addon on `client` with the strings of `lang`, and `more` besides.
local function on(client, lang, more)
    local ns, m = T.newAddon{ mock = function(m)
        for name, text in pairs(STRINGS[lang or "enUS"]) do m[name] = text end
        for name, text in pairs(more or {}) do m[name] = text end
        m._G = setmetatable({}, { __index = function(_, k)
            local v = rawget(m, k)
            if v ~= nil then return v end
            return _G[k]
        end, __newindex = function(_, k, v) _G[k] = v end })
    end }
    Client.apply(m, client)
    return ns
end

local function lineOf(keys, set)
    local gives = {}
    for i, key in ipairs(keys) do gives[i] = { key, 1 } end
    return { gives = gives, set = set }
end

-- "the name as the line has it=whose color", for each, in the line's order; "none" for a line with no name.
local function spans(ns, text, keys, primary)
    local out = {}
    for i, one in ipairs(ns.StatColors.Spans(text, lineOf(keys), primary) or {}) do
        out[i] = text:sub(one[1], one[2]) .. "=" .. one[3]
    end
    return out[1] and table.concat(out, "|") or "none"
end

test("span_short, span_armor: the name after the amount", function()
    local ns = on("forever")
    assertEqual(spans(ns, "+13 Intellect", { "intellect" }), "Intellect=intellect")
    assertEqual(spans(ns, "92 Armor", { "armor" }), "Armor=armor")
    assertEqual(spans(ns, "(11.7 damage per second)", { "weaponDps" }), "damage per second=weaponDps")
end)

test("span_sentence, span_turned, span_percent: the name inside a sentence, whatever its capitals", function()
    local ns = on("forever")
    assertEqual(spans(ns, "Equip: Increases attack power by 44.", { "rangedAttackPower", "attackPower" }), "attack power=attackPower")
    -- red under: "Hit (Spell)" looked for as the client writes it alone, which colors "hit" and leaves "spell"
    assertEqual(spans(ns, "Equip: Increases your spell hit rating by 16.", { "spellHit" }), "spell hit=spellHit")
    assertEqual(spans(ns, "Equip: Improves your chance to hit by 1.6%.", { "hitPercent" }), "hit=hit")
    -- a skill's own name is its input's, and its color the weapon skill's
    assertEqual(spans(ns, "Equip: Increases daggers skill by 3.", { "skillDaggers" }), "daggers skill=weaponSkill")
end)

test("span_shared: one name for several stats is the first's in the catalog, and a name of its own its own", function()
    local ns = on("forever")
    -- red under: the order of the line's own list
    assertEqual(spans(ns, "+10 Hit", { "spellHit", "rangedHit", "hit" }), "Hit=hit")
    assertEqual(spans(ns, "+27 Spell Power", { "healing", "spellDamage" }), "Spell Power=spellDamage")
    assertEqual(spans(ns, "+8 Hit (Spell)", { "spellHit" }), "Hit (Spell)=spellHit")
end)

test("span_two: each stat of a line has its own name", function()
    local ns = on("forever")
    assertEqual(spans(ns, "Stamina +4 and Armor +32", { "armor", "stamina" }), "Stamina=stamina|Armor=armor")
end)

test("span_resist_all: All Resistances has Spell penetration's color, as EllesmereUI gives it", function()
    local ns = on("forever")
    assertEqual(spans(ns, "+10 to All Resistances", RESISTS), "to All Resistances=spellPenetration")
    ns = on("forever", nil, { ITEM_MOD_SPELL_RESISTANCE_ALL_SCHOOLS_SHORT = "All Resistances" })
    assertEqual(spans(ns, "+10 to All Resistances", RESISTS), "All Resistances=spellPenetration")
    assertEqual(spans(ns, "+10 Fire Resistance", { "fireResist" }), "Fire Resistance=fireResist")
end)

test("span_regen: a sentence that restores mana names mana", function()
    local ns = on("forever", nil, { ITEM_MOD_MANA_SHORT = "Mana" })
    assertEqual(spans(ns, "Equip: Restores 5 Mana per 5 sec.", { "manaRegen" }), "Mana=manaRegen")
end)

test("span_whole_word: a name inside another word is none, and one name is colored once", function()
    local ns = on("forever")
    local text = "Equip: The white wolf improves your hit, and hit again, by 1%."
    local found = ns.StatColors.Spans(text, lineOf{ "hit" })
    -- red under: "white" colored in the middle
    assertEqual(#found, 1)
    assertEqual(found[1][1], text:find("hit,", 1, true))
end)

test("span_none: a line that does not say the stat's name has none, and neither has a line with no stat", function()
    local ns = on("forever")
    assertEqual(spans(ns, "Equip: Increases damage and healing done by magical spells and effects by up to 27.",
        { "spellDamage", "healing" }), "none")
    assertEqual(spans(ns, "+5 Nonsense", {}), "none")
    assertEqual(spans(ns, "+5 something with 3 numbers", { "stamina" }), "none")
end)

test("span_korean: a name before its amount, in letters that are several bytes", function()
    assertEqual(spans(on("forever", "koKR"), "체력 +7", { "stamina" }), "체력=stamina")
end)

test("span_primary: Retail's Primary Stat is your own main attribute's", function()
    local ns = on("retail", nil, { SPEC_FRAME_PRIMARY_STAT = "Primary Stat: %s" })
    local mains = { "strength", "agility", "intellect" }
    -- red under: always Strength, the first in the catalog
    assertEqual(spans(ns, "+32 Primary Stat", mains, 2), "Primary Stat=agility")
    assertEqual(spans(ns, "+32 Primary Stat", mains, 4), "Primary Stat=intellect")
    assertEqual(spans(ns, "+32 Primary Stat", mains), "Primary Stat=strength")
    assertEqual(spans(ns, "Increases your Primary Stat by 32.", mains, 2), "Primary Stat=agility")
end)

test("paint_qualifier: the words in brackets stay out of the color", function()
    local C = NS.StatColors
    assertEqual(C.Paint("manaRegenResting", false, "MP5 (not casting)"), "|cff76a8c0MP5|r (not casting)")
    assertEqual(C.Paint("intellect", true, "Intellect"), "|cff69ccf0Intellect|r")
end)
