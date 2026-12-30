local _, NS = ...
-- defaults/Catalog.lua — every stat this addon knows: the results it can show (spec: "The stats") and the
-- item stats that only feed one. Data and three lookups; nothing here asks the client for a value.
--
-- A row:
--   key      the catalog key, used by the reader, the converter, the comparer and the settings
--   group    attributes | basics | physical | spell | defense | retail
--   format   how a result is written: number | percent | regen (one decimal) | speed (two decimals)
--   label    what the player reads
--   clients  a Compat.ForClient declaration; absent means both. A row a client does not have is not there
--   stats    the C_Item.GetItemStats keys that count toward it
--   lines    more client strings a tooltip line can be written with (modules/LineText.lua derives the
--            usual ones from `stats`). A string that holds two numbers is { name, which number }
--   main     an attribute Retail's gems can mean by "Primary Stat"
--   school   the client strings naming a resistance's school
--   rating   the client's rating index (CR_* in Blizzard's PaperDollFrame.lua, the same on both clients): the
--            item's points are rating, and a client function says what percentage they are worth
--
-- In an ITEM's stats a row with a `rating` holds the rating points the item gives; in a RESULT it holds
-- the percentage those are worth (modules/Converter.lua). One key, two units, on purpose: the
-- result of 16 `spellHit` is 1.6% `spellHit`.
--
-- The GetItemStats keys and the TOOLTIP_ITEM_STAT_* names are the client's own GlobalStrings, WoW Forever
-- and Retail 12.0, read from the public client export (Ketho/BlizzardInterfaceResources, branches forever
-- and live, 2026-12-30). Which of them GetItemStats really answers is probe P-ITEM1.

NS.Catalog = {}
local Catalog = NS.Catalog
local L = NS.L

local FOREVER = { "forever" }
local RETAIL = { "retail" }

Catalog.GROUPS = { "attributes", "basics", "physical", "spell", "defense", "retail" }
-- What the settings pages call them.
Catalog.GROUP_LABEL = {
    attributes = L["Attributes"], basics = L["Health, mana and armor"], physical = L["Physical attacks"],
    spell = L["Spells"], defense = L["Defenses"], retail = L["Secondary stats"],
}

local rows = {}
Catalog.ROWS = rows

local function row(group, key, format, label, stats, more)
    local out = { key = key, group = group, format = format, label = label, stats = stats or {}, lines = {} }
    for k, v in pairs(more or {}) do out[k] = v end
    rows[#rows + 1] = out
end

-- ── Attributes ────────────────────────────────────────────────────────────────────────────────
row("attributes", "strength", "number", L["Strength"], { "ITEM_MOD_STRENGTH_SHORT" }, { main = true })
row("attributes", "agility", "number", L["Agility"], { "ITEM_MOD_AGILITY_SHORT" }, { main = true })
row("attributes", "stamina", "number", L["Stamina"], { "ITEM_MOD_STAMINA_SHORT" })
row("attributes", "intellect", "number", L["Intellect"], { "ITEM_MOD_INTELLECT_SHORT" }, { main = true })
row("attributes", "spirit", "number", L["Spirit"], { "ITEM_MOD_SPIRIT_SHORT" }, { clients = FOREVER })

-- ── Basics ────────────────────────────────────────────────────────────────────────────────────
row("basics", "health", "number", L["Health"], { "ITEM_MOD_HEALTH_SHORT" })
row("basics", "mana", "number", L["Mana"], { "ITEM_MOD_MANA_SHORT" })
row("basics", "manaRegen", "regen", L["Mana per 5s"],
    { "ITEM_MOD_MANA_REGENERATION_SHORT", "ITEM_MOD_POWER_REGEN0_SHORT" },
    { clients = FOREVER, lines = { "TOOLTIP_ITEM_STAT_MANA_REGEN_INCREASE" } })
-- Spirit's, never an item's own line.
row("basics", "manaRegenResting", "regen", L["Mana per 5s (not casting)"], nil, { clients = FOREVER })
row("basics", "healthRegen", "regen", L["Health per 5s"],
    { "ITEM_MOD_HEALTH_REGENERATION_SHORT", "ITEM_MOD_HEALTH_REGEN_SHORT" },
    { clients = FOREVER, lines = { "TOOLTIP_ITEM_STAT_HEALTH_REGEN_INCREASE" } })
row("basics", "armor", "number", L["Armor"], { "RESISTANCE0_NAME", "ITEM_MOD_EXTRA_ARMOR_SHORT" },
    { lines = { "ARMOR_TEMPLATE", "TOOLTIP_ITEM_STAT_ARMOR_INCREASE" } })

-- ── Physical ──────────────────────────────────────────────────────────────────────────────────
row("physical", "attackPower", "number", L["Attack power"],
    { "ITEM_MOD_ATTACK_POWER_SHORT", "ITEM_MOD_MELEE_ATTACK_POWER_SHORT" },
    { lines = { "TOOLTIP_ITEM_STAT_ATTACK_POWER_INCREASE" } })
-- Attack power on an item counts for both melee and ranged.
row("physical", "rangedAttackPower", "number", L["Ranged attack power"],
    { "ITEM_MOD_ATTACK_POWER_SHORT", "ITEM_MOD_RANGED_ATTACK_POWER_SHORT" },
    { lines = { "TOOLTIP_ITEM_STAT_ATTACK_POWER_INCREASE", "TOOLTIP_ITEM_STAT_RANGED_ATTACK_POWER_INCREASE" } })
-- On WoW Forever plain hit and plain crit count for melee, ranged and spells alike; the ratings and percentages that name
-- one kind of attack count for that kind alone.
--   Hit   /rtm probe, 2026-12-30: one item with "chance to hit by 1.6%" gives a hunter 16 of ratings 6, 7 and 8.
--   Crit  Blizzard's data, build 1.60.1.71619, read 2026-12-30: every spell worded "Improves your chance to get a
--         critical strike by" some percentage raises spells too. 436239 does it with aura 290 (all crit), 1220596 with 52
--         and 57 (attacks, spells), and 1299738 with rating mask 1792, which is ratings 9, 10 and 11. An item's plain crit
--         prints the same sentence, and caster items carry it (Robe of the Archmage, 14152).
--         https://wago.tools/db2/SpellEffect?build=1.60.1.71619 and .../db2/ItemSparse
row("physical", "hit", "percent", L["Hit"], { "ITEM_MOD_HIT_RATING_SHORT", "ITEM_MOD_HIT_MELEE_RATING_SHORT" },
    { clients = FOREVER, rating = 6 })
row("physical", "crit", "percent", L["Crit"], { "ITEM_MOD_CRIT_RATING_SHORT", "ITEM_MOD_CRIT_MELEE_RATING_SHORT" },
    { rating = 9 })
row("physical", "rangedHit", "percent", L["Ranged hit"],
    { "ITEM_MOD_HIT_RATING_SHORT", "ITEM_MOD_HIT_RANGED_RATING_SHORT" }, { clients = FOREVER, rating = 7 })
row("physical", "rangedCrit", "percent", L["Ranged crit"],
    { "ITEM_MOD_CRIT_RATING_SHORT", "ITEM_MOD_CRIT_RANGED_RATING_SHORT" }, { clients = FOREVER, rating = 10 })
row("physical", "haste", "percent", L["Haste"], { "ITEM_MOD_HASTE_RATING_SHORT" }, { rating = 18 })
row("physical", "expertise", "percent", L["Expertise"], { "ITEM_MOD_EXPERTISE_RATING_SHORT" },
    { clients = FOREVER, rating = 24 })
-- The items' own lines name a weapon kind; those are the skill inputs below.
row("physical", "weaponSkill", "number", L["Weapon skill"], nil, { clients = FOREVER })
row("physical", "weaponDps", "regen", L["Weapon damage per second"], { "ITEM_MOD_DAMAGE_PER_SECOND_SHORT" },
    { lines = { "DPS_TEMPLATE" } })
-- Printed beside the damage line, never by GetItemStats (modules/Reader.lua).
row("physical", "weaponSpeed", "speed", L["Weapon speed"])

-- ── Spell ─────────────────────────────────────────────────────────────────────────────────────
local HEAL_AND_DAMAGE = "TOOLTIP_ITEM_STAT_SPELL_HEALING_INCREASE_DAMAGE_INCREASE"
row("spell", "spellDamage", "number", L["Spell damage"],
    { "ITEM_MOD_SPELL_POWER_SHORT", "ITEM_MOD_SPELL_DAMAGE_DONE_SHORT" },
    { clients = FOREVER, lines = { "TOOLTIP_ITEM_STAT_SPELL_POWER_INCREASE", "TOOLTIP_ITEM_STAT_SPELL_DAMAGE_INCREASE",
                                   { HEAL_AND_DAMAGE, 2 } } })

local function schoolDamage(key, label, school)
    row("spell", key, "number", label, { "ITEM_MOD_" .. school .. "_DAMAGE_DONE_SHORT" },
        { clients = FOREVER, lines = { "TOOLTIP_ITEM_STAT_" .. school .. "_DAMAGE_INCREASE" } })
end
schoolDamage("holyDamage", L["Holy damage"], "HOLY")
schoolDamage("fireDamage", L["Fire damage"], "FIRE")
schoolDamage("natureDamage", L["Nature damage"], "NATURE")
schoolDamage("frostDamage", L["Frost damage"], "FROST")
schoolDamage("shadowDamage", L["Shadow damage"], "SHADOW")
schoolDamage("arcaneDamage", L["Arcane damage"], "ARCANE")

row("spell", "healing", "number", L["Healing"],
    { "ITEM_MOD_SPELL_POWER_SHORT", "ITEM_MOD_SPELL_HEALING_DONE_SHORT" },
    { clients = FOREVER, lines = { "TOOLTIP_ITEM_STAT_SPELL_POWER_INCREASE", "TOOLTIP_ITEM_STAT_SPELL_HEALING_INCREASE",
                                   { HEAL_AND_DAMAGE, 1 } } })
row("spell", "spellHit", "percent", L["Spell hit"], { "ITEM_MOD_HIT_RATING_SHORT", "ITEM_MOD_HIT_SPELL_RATING_SHORT" },
    { clients = FOREVER, rating = 8 })
row("spell", "spellCrit", "percent", L["Spell crit"],
    { "ITEM_MOD_CRIT_RATING_SHORT", "ITEM_MOD_CRIT_SPELL_RATING_SHORT" },
    { clients = FOREVER, rating = 11 })
-- The client's haste sentence names attack speed and casting speed both.
row("spell", "spellHaste", "percent", L["Spell haste"], { "ITEM_MOD_HASTE_RATING_SHORT" },
    { clients = FOREVER, rating = 20 })
row("spell", "spellPenetration", "number", L["Spell penetration"], { "ITEM_MOD_SPELL_PENETRATION_SHORT" },
    { clients = FOREVER, lines = { "TOOLTIP_ITEM_STAT_SPELL_PENETRATION_INCREASE" } })

-- ── Defense ───────────────────────────────────────────────────────────────────────────────────
-- The client's own words are "Increases defense skill by": points of skill, not a rating to convert.
row("defense", "defense", "number", L["Defense"], { "ITEM_MOD_DEFENSE_SKILL_RATING_SHORT" },
    { clients = FOREVER, lines = { "TOOLTIP_ITEM_STAT_DEFENSE_INCREASE" } })
row("defense", "dodge", "percent", L["Dodge"], { "ITEM_MOD_DODGE_RATING_SHORT" }, { rating = 3 })
row("defense", "parry", "percent", L["Parry"], { "ITEM_MOD_PARRY_RATING_SHORT" }, { rating = 4 })
row("defense", "block", "percent", L["Block"], { "ITEM_MOD_BLOCK_RATING_SHORT" }, { rating = 5 })
row("defense", "blockValue", "number", L["Block value"], { "ITEM_MOD_BLOCK_VALUE_SHORT" },
    { clients = FOREVER, lines = { "SHIELD_BLOCK_TEMPLATE", "TOOLTIP_ITEM_STAT_BLOCK_VALUE_INCREASE" } })

-- "All Resistances" is these five: no item gives Holy resistance through it.
local function resistance(key, label, index, school)
    row("defense", key, "number", label, { "RESISTANCE" .. index .. "_NAME", "ITEM_MOD_SPELL_RESISTANCE_ALL_SCHOOLS_SHORT" },
        { clients = FOREVER,
          lines = { "ITEM_RESIST_ALL", "TOOLTIP_ITEM_STAT_SPELL_RESISTANCE_ALL_SCHOOLS_INCREASE" },
          school = { "DAMAGE_SCHOOL" .. (index + 1), "STRING_SCHOOL_" .. school, "RESISTANCE_TYPE" .. index } })
end
resistance("fireResist", L["Fire resistance"], 2, "FIRE")
resistance("natureResist", L["Nature resistance"], 3, "NATURE")
resistance("frostResist", L["Frost resistance"], 4, "FROST")
resistance("shadowResist", L["Shadow resistance"], 5, "SHADOW")
resistance("arcaneResist", L["Arcane resistance"], 6, "ARCANE")

-- ── Retail ────────────────────────────────────────────────────────────────────────────────────
row("retail", "mastery", "percent", L["Mastery"], { "ITEM_MOD_MASTERY_RATING_SHORT" }, { clients = RETAIL, rating = 26 })
row("retail", "versatility", "percent", L["Versatility"], { "ITEM_MOD_VERSATILITY" }, { clients = RETAIL, rating = 29 })
row("retail", "leech", "percent", L["Leech"], { "ITEM_MOD_CR_LIFESTEAL_SHORT" }, { clients = RETAIL, rating = 17 })
row("retail", "avoidance", "percent", L["Avoidance"], { "ITEM_MOD_CR_AVOIDANCE_SHORT" }, { clients = RETAIL, rating = 21 })
row("retail", "speed", "percent", L["Speed"], { "ITEM_MOD_CR_SPEED_SHORT" }, { clients = RETAIL, rating = 14 })

-- ── Inputs: item stats that are no result of their own ────────────────────────────────────────
--   gives   the results it adds to
--   unit    "percent": the line prints the percentage itself, so it needs no conversion, and it is left
--           out where GetItemStats already answered the same thing as a rating
--           "skill": points of one weapon skill
--   repeats the GetItemStats key whose rating the client prints as this percentage: with both on an item, they are
--           one stat told twice
--   spells  spells whose description is the line's words. An item's equip effect prints its spell's description,
--           which no client string holds, so the client is asked for it and it comes in the player's language. The
--           amount in it is ignored. More than one where a translation words them differently. Source:
--           https://wago.tools/db2/Spell?build=1.60.1.71619, read 2026-12-30

local inputs = {}
Catalog.INPUTS = inputs

local function percentInput(key, string, gives, rating, spells)
    inputs[#inputs + 1] = { key = key, unit = "percent", gives = gives, clients = FOREVER, stats = {},
                            repeats = rating and "ITEM_MOD_" .. rating .. "_RATING_SHORT", spells = spells,
                            lines = string and { "TOOLTIP_ITEM_STAT_" .. string .. "_INCREASE" } or {} }
end
percentInput("hitPercent", "HIT_PERCENT", { "hit", "rangedHit", "spellHit" }, "HIT", { 15464 })
percentInput("critPercent", "CRIT_PERCENT", { "crit", "rangedCrit", "spellCrit" }, "CRIT", { 436239, 1220596 })
percentInput("hastePercent", "HASTE_PCT", { "haste", "spellHaste" }, "HASTE")
percentInput("expertisePercent", "EXPERTISE_PCT", { "expertise" }, "EXPERTISE")
percentInput("dodgePercent", "DODGE_PCT", { "dodge" }, "DODGE")
percentInput("parryPercent", "PARRY_PCT", { "parry" }, "PARRY")
percentInput("blockPercent", "BLOCK_CHANCE", { "block" }, "BLOCK")
-- For one kind of attack. The client has no string for these.
percentInput("rangedHitPercent", nil, { "rangedHit" }, "HIT_RANGED", { 22780, 1294769 })
percentInput("spellHitPercent", nil, { "spellHit" }, "HIT_SPELL", { 23727 })
percentInput("meleeCritPercent", nil, { "crit" }, "CRIT_MELEE", { 7597 })
percentInput("rangedCritPercent", nil, { "rangedCrit" }, "CRIT_RANGED", { 9132, 1310308, 450403 })
percentInput("physicalCritPercent", nil, { "crit", "rangedCrit" }, nil, { 1318954 })
percentInput("spellCritPercent", nil, { "spellCrit" }, "CRIT_SPELL", { 18384, 1318956 })

-- The three two-handed skills have no TOOLTIP_ITEM_STAT_* string.
local function skillInput(key, name, string)
    local line = "TOOLTIP_ITEM_STAT_SKILL_" .. (string or name) .. "_INCREASE"
    inputs[#inputs + 1] = { key = key, unit = "skill", gives = { "weaponSkill" }, clients = FOREVER,
                            stats = { "ITEM_MOD_" .. name .. "_SHORT" },
                            lines = string ~= false and { line } or {} }
end
skillInput("skillAxes", "AXES")
skillInput("skillTwoHandedAxes", "TWOHANDED_AXES", false)
skillInput("skillBows", "BOWS")
skillInput("skillCrossbows", "CROSSBOWS")
skillInput("skillDaggers", "DAGGERS")
skillInput("skillFistWeapons", "FIST_WEAPONS")
skillInput("skillGuns", "GUNS")
skillInput("skillMaces", "MACES")
skillInput("skillTwoHandedMaces", "TWOHANDED_MACES", false)
skillInput("skillPolearms", "POLEARMS")
skillInput("skillStaves", "STAVES")
skillInput("skillSwords", "SWORDS")
skillInput("skillTwoHandedSwords", "TWOHANDED_SWORDS", false)
skillInput("skillThrown", "THROWN", "THROWN_WEAPONS")
skillInput("skillWands", "WANDS")

-- ── Lookups ───────────────────────────────────────────────────────────────────────────────────

local byKey = {}
for _, list in ipairs({ rows, inputs }) do
    for _, r in ipairs(list) do byKey[r.key] = r end
end

--- The row with this key, a result or an input, whatever the client.
function Catalog.Get(key) return byKey[key] end

--- Whether this client has the row.
function Catalog.Has(key)
    local r = byKey[key]
    return r ~= nil and NS.Compat.ForClient(r.clients)
end

local lists = { [rows] = {}, [inputs] = {} }                -- [rows or inputs] = { [client] = the ones it has }

local function onThisClient(list)
    local client = NS.Compat.ClientKey() or "none"
    local out = lists[list][client]
    if out then return out end
    out = {}
    lists[list][client] = out
    for _, r in ipairs(list) do
        if NS.Compat.ForClient(r.clients) then out[#out + 1] = r end
    end
    return out
end

--- The results this client has, in catalog order. One list, kept: read it, never write to it.
function Catalog.List() return onThisClient(rows) end

--- The inputs this client has, likewise.
function Catalog.Inputs() return onThisClient(inputs) end
