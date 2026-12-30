local _, NS = ...
-- defaults/Talents_Forever.lua — the WoW Forever talents that raise a stat by a percentage, or turn one stat
-- into another, and the racial traits that raise one. Data only; modules/Context.lua keeps the rows that are yours.
--
-- Source: the game's own data tables, WoW Forever build 1.60.1.71619, as published by wago.tools and read
-- 2026-12-30. Each row carries two links: `source`, the talent's effects (which stat, by the effect's aura
-- and its values), and `rankSource`, the percentage at each rank. The talent's own description in
-- wago.tools/db2/Spell says the same in words, and was read for every row.
--
-- A row:
--   class, spell, name   whose talent, and its spell, which is how the talent tree names it
--   race                 in place of `class` for a racial trait: UnitRace's second return. It has one rank, whose
--                        percentage is in `source`, and `rankSource` says which race has it (RaceMasks)
--   raises               what it raises: a catalog key, or "itemArmor", the armor printed on items alone
--   turns, into          the stat it reads and the catalog key it adds to. "regen" is Spirit's mana regen,
--                        the part of it that goes on while you cast
--   ranks                the percentage at each rank
--   estimate             true would mark a row taken from a published formula. There is none
--
-- LEFT OUT, each named in docs/known-limitations.md: a talent that counts only in a form, with a pet or for a
-- while. One that adds a flat amount turns nothing into anything and is no part of an item's worth.

local BUILD = "1.60.1.71619"
local TABLES = "https://wago.tools/db2/"

NS.Talents_Forever = { BUILD = BUILD, ROWS = {} }
local ROWS = NS.Talents_Forever.ROWS

local function row(class, spell, name, ranks, curve)
    local out = { class = class, spell = spell, name = name, ranks = ranks,
                  source = TABLES .. "SpellEffect?build=" .. BUILD .. "&filter[SpellID]=" .. spell,
                  rankSource = TABLES .. "CurvePoint?build=" .. BUILD .. "&filter[CurveID]=" .. curve }
    ROWS[#ROWS + 1] = out
    return out
end

local function raises(class, spell, name, what, ranks, curve)
    row(class, spell, name, ranks, curve).raises = what
end

local function turns(class, spell, name, what, into, ranks, curve)
    local out = row(class, spell, name, ranks, curve)
    out.turns, out.into = what, into
end

-- Druid
raises("DRUID", 17003, "Heart of the Wild", "intellect", { 2, 4, 6, 8, 10 }, 85361)
raises("DRUID", 1309631, "Living Spirit", "spirit", { 5, 10, 15 }, 85407)
turns("DRUID", 17106, "Reflection", "regen", "manaRegen", { 17, 33, 50 }, 85365)
turns("DRUID", 1223242, "Natural Instinct", "intellect", "healing", { 12, 25 }, 125352)

-- Hunter
raises("HUNTER", 19168, "Lightning Reflexes", "agility", { 3, 6, 9, 12, 15 }, 109548)
raises("HUNTER", 19255, "Survivalist", "health", { 2, 4, 6, 8, 10 }, 82789)
turns("HUNTER", 1223984, "Careful Aim", "intellect", "attackPower", { 20, 40, 60, 80, 100 }, 104810)
turns("HUNTER", 1223984, "Careful Aim", "intellect", "rangedAttackPower", { 20, 40, 60, 80, 100 }, 82810)
turns("HUNTER", 19590, "Bestial Discipline", "regen", "manaRegen", { 25, 50 }, 82816)

-- Mage
raises("MAGE", 11232, "Arcane Mind", "intellect", { 2, 4, 6, 8, 10 }, 83100)
turns("MAGE", 28574, "Arcane Resilience", "intellect", "armor", { 25, 50, 75 }, 126757)
turns("MAGE", 18462, "Arcane Meditation", "regen", "manaRegen", { 17, 33, 50 }, 83101)

-- Paladin
raises("PALADIN", 20262, "Divine Strength", "strength", { 2, 4, 6, 8, 10 }, 127941)
raises("PALADIN", 20257, "Divine Intellect", "intellect", { 2, 4, 6, 8, 10 }, 82973)
raises("PALADIN", 20143, "Toughness", "itemArmor", { 2, 4, 6, 8, 10 }, 82950)
raises("PALADIN", 20150, "Shield Specialization", "blockValue", { 15, 30 }, 110326)
turns("PALADIN", 1311084, "Champion of the Light", "intellect", "spellDamage", { 12, 24, 36, 48, 60 }, 110350)
turns("PALADIN", 1310899, "Reverence", "regen", "manaRegen", { 15, 30 }, 110321)

-- Priest
raises("PRIEST", 18551, "Mental Strength", "intellect", { 2, 4, 6, 8, 10 }, 83132)
turns("PRIEST", 14901, "Spiritual Guidance", "spirit", "spellDamage", { 1, 3, 5, 6, 8 }, 83160)
turns("PRIEST", 14901, "Spiritual Guidance", "spirit", "healing", { 5, 10, 15, 20, 25 }, 87617)
turns("PRIEST", 14521, "Meditation", "regen", "manaRegen", { 17, 33, 50 }, 83138)

-- Shaman
raises("SHAMAN", 17485, "Ancestral Knowledge", "intellect", { 2, 4, 6, 8, 10 }, 85266)
raises("SHAMAN", 16252, "Toughness", "stamina", { 2, 4, 6, 8, 10 }, 85301)
raises("SHAMAN", 16184, "Improved Reincarnation", "health", { 2, 4 }, 85310)
turns("SHAMAN", 415140, "Mental Dexterity", "intellect", "attackPower", { 33, 66, 100 }, 85272)
turns("SHAMAN", 30812, "Mental Quickness", "intellect", "spellDamage", { 15, 30 }, 85302)
turns("SHAMAN", 30812, "Mental Quickness", "intellect", "healing", { 15, 30 }, 85303)
turns("SHAMAN", 1223033, "Mindfulness", "regen", "manaRegen", { 17, 33, 50 }, 85316)

-- Warlock
raises("WARLOCK", 18697, "Demonic Embrace", "stamina", { 3, 6, 9, 12, 15 }, 83212)
raises("WARLOCK", 18731, "Fel Vitality", "mana", { 5, 10, 15 }, 103061)

-- Racial traits
local function racial(race, spell, name, what, percent)
    local out = row(nil, spell, name, { percent }, 0)
    out.race, out.raises = race, what
    out.rankSource = TABLES .. "SkillLineAbility?build=" .. BUILD .. "&filter[Spell]=" .. spell
end
racial("Human", 20598, "The Human Spirit", "spirit", 10)
racial("Gnome", 20591, "Expansive Mind", "mana", 5)
racial("Tauren", 20550, "Endurance", "health", 5)
