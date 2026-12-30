-- tests/test_converter.lua — modules/Converter.lua: what an item's stats give a character (spec §4). Each case
-- names its client, so both are covered whichever profile this run loads. The character is tests/character.lua's.
local T = _G.RTM_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue
local character = dofile("tests/character.lua")

local ANCESTRAL_KNOWLEDGE, ARCANE_MIND = 17485, 11232

local function convert(client, who, stats, opts)
    local ns = character(client, who)
    return ns.Converter.Convert(stats, ns.Context.Get(), opts), ns
end

local function near(row, want, what)
    local got = row and row.value
    assertTrue(got ~= nil and math.abs(got - want) < 0.0001, (what or "") .. " wanted " .. want .. ", got " .. tostring(got))
end

test("convert_spell_hit_16_is_1_6: 16 spell hit rating is 1.6%", function()
    near(convert("forever", {}, { spellHit = 16 }).spellHit, 1.6)
end)

test("convert_spell_crit_28_is_2: 28 spell crit rating is 2%, and says what it came from", function()
    local got = convert("forever", {}, { spellCrit = 28 }).spellCrit
    near(got, 2)
    assertEqual(got.from[1].key, "spellCrit")
    assertEqual(got.from[1].amount, 28)
    near(got.from[1], 2)
end)

test("convert_int_13_mana_202_8: 13 Intellect with a talent worth 4% is 202.8 mana", function()
    -- 13 x 1.04 x 15. Red under: a talent left out (195), or the first 20 points charged to an item (< 202.8)
    local got = convert("forever", { talents = { [ARCANE_MIND] = 2 } }, { intellect = 13 })
    near(got.mana, 202.8)
    near(got.intellect, 13.52)
    assertEqual(got.mana.from[1].amount, 13)       -- what the item prints, not what the talent makes of it
    near(got.spellCrit, 13.52 / 60)
end)

test("convert_first_20_stat_points: the first 20 give one each", function()
    local low = { stats = { 20, 20, 15, 10, 10 } }
    local got = convert("forever", low, { stamina = 10, intellect = 30 })
    near(got.health, 5 + 5 * 10, "stamina from 15")
    near(got.mana, 10 + 20 * 15, "intellect from 10")
    -- Retail has no such step.
    near(convert("retail", low, { stamina = 10 }).health, 100, "Retail")
end)

test("convert_dr_marginal_retail: a rating is worth what it adds on top of yours", function()
    local function curve(points) return math.min(points, 1000) / 50 + math.max(0, points - 1000) / 100 end
    local who = { ratings = { [9] = 1000 }, curve = curve }
    near(convert("retail", who, { crit = 200 }).crit, 2, "past the break")
    -- With the worn item's 200 taken off first, the new one starts at 800 and gets the better rate.
    near(convert("retail", who, { crit = 200 }, { without = { crit = 200 } }).crit, 4, "in its place")
end)

test("convert: a swap's two totals differ by exactly what changes", function()
    local function curve(points) return math.sqrt(points) end
    local ns = character("retail", { ratings = { [9] = 500 }, curve = curve })
    local ctx, worn = ns.Context.Get(), { crit = 120 }
    local total = ns.Converter.Convert({ crit = 300 }, ctx, { without = worn }).crit.value
    local before = ns.Converter.Convert(worn, ctx, { without = worn }).crit.value
    assertTrue(math.abs((total - before) - (curve(680) - curve(500))) < 0.0001)
end)

test("convert_warrior_no_mana: a class without mana gets none, from any stat", function()
    for _, class in ipairs({ "WARRIOR", "ROGUE" }) do
        local got = convert("forever", { class = class }, { intellect = 20, spirit = 10, mana = 50, manaRegen = 4 })
        assertEqual(got.mana, nil)
        assertEqual(got.manaRegen, nil)
        assertEqual(got.manaRegenResting, nil)
        assertTrue(got.healthRegen ~= nil, "Spirit still regenerates health")
    end
end)

test("convert_shield_class_block_value: 1 for each 20 Strength you reach, for the shield classes", function()
    local who = { class = "WARRIOR", stats = { 95, 50, 100, 30, 30 } }
    near(convert("forever", who, { strength = 10 }).blockValue, 1, "95 to 105")
    who.stats[1] = 100
    assertEqual(convert("forever", who, { strength = 10 }).blockValue, nil)          -- 100 to 110 reaches nothing
    who.class = "MAGE"
    assertEqual(convert("forever", who, { strength = 40 }).blockValue, nil)
end)

test("convert_missing_api_drops_line: no function, no line, and nothing in its place", function()
    local got = convert("forever", { change = function(m)
        m.GetSpellCritChanceFromStat, m.UnitHPPerStamina, m.GetCombatRatingBonusForCombatRatingValue = nil, nil, nil
        m.GetDodgeChanceFromAttribute = function() error("planted", 0) end
    end }, { intellect = 10, stamina = 10, spellHit = 16, agility = 10 })
    assertEqual(got.spellCrit, nil)
    assertEqual(got.health, nil)
    assertEqual(got.spellHit, nil)
    assertEqual(got.dodge, nil)
    near(got.mana, 150, "the rest still answers")
    near(got.armor, 20)
end)

test("convert_secret_uses_last_plain: in a fight the last plain values do the work", function()
    local ns, m, who = character("forever", { ratings = { [8] = 16 } })
    local stats = { intellect = 10, agility = 10, spellHit = 16 }
    local before = ns.Converter.Convert(stats, ns.Context.Get())
    local restore = T.installSecretValue(m)
    who.hide, who.fighting = T.secret, true
    ns.addon:OnCharacterValues()
    local ok, during = pcall(function() return ns.Converter.Convert(stats, ns.Context.Get()) end)
    restore()
    assertTrue(ok, tostring(during))
    for key, row in pairs(before) do near(during[key], row.value, key) end
end)

test("convert_low_level: a level 1 character with nothing to divide by", function()
    local got = convert("forever", { level = 1, stats = { 0, 0, 0, 0, 0 }, change = function(m) m.C_Traits = nil end },
        { strength = 1, agility = 1, stamina = 1, intellect = 1, spirit = 1, spellHit = 1 })
    near(got.mana, 1)
    near(got.health, 1)
    assertEqual(got.dodge, nil)                    -- a share of no Agility is not a number
    assertEqual(got.manaRegenResting, nil)
    for key, row in pairs(got) do
        assertTrue(row.value == row.value and math.abs(row.value) < math.huge, key .. " is not a number")
    end
end)

test("convert_client_answer_not_estimate: only a published formula carries the mark", function()
    local ns = character("forever", { talents = { [ARCANE_MIND] = 5, [28574] = 1 } })
    local ctx = ns.Context.Get()
    local stats = { intellect = 10, agility = 10, stamina = 10, spirit = 10, spellHit = 8 }
    for key, row in pairs(ns.Converter.Convert(stats, ctx)) do assertEqual(row.estimate, false, key) end
    -- A talent row that came from a formula would mark what it feeds and nothing else.
    ctx.talents.turns[1] = { percent = 50, row = { turns = "intellect", into = "armor", spell = 1, estimate = true } }
    local got = ns.Converter.Convert(stats, ctx)
    assertEqual(got.armor.estimate, true)
    assertEqual(got.mana.estimate, false)
end)

test("convert: Agility gives crit, dodge, armor and both attack powers on WoW Forever", function()
    local got = convert("forever", { class = "HUNTER" }, { agility = 20, attackPower = 10, rangedAttackPower = 10 })
    near(got.attackPower, 30)
    near(got.rangedAttackPower, 50)
    near(got.crit, 1)
    near(got.rangedCrit, 1)
    near(got.dodge, 1)
    near(got.armor, 40)
    assertEqual(#got.attackPower.from, 2)
end)

test("convert: Spirit's mana regen is its own result, and a talent sends part of it on while you cast", function()
    -- 120 Spirit is 6 mana a second, so 12 is 3 every 5 seconds.
    local plain = convert("forever", { class = "PRIEST" }, { spirit = 12, manaRegen = 4 })
    near(plain.manaRegenResting, 3)
    near(plain.manaRegen, 4)
    near(plain.healthRegen, 12 / 10 * 5 * 0.75)
    local talented = convert("forever", { class = "PRIEST", talents = { [14521] = 3, [14901] = 5 } }, { spirit = 12, manaRegen = 4 })
    near(talented.manaRegen, 5.5)
    near(talented.manaRegenResting, 3)
    near(talented.spellDamage, 0.96)
    near(talented.healing, 3)
    assertEqual(talented.healing.from[1].key, "spirit")
end)

test("convert: a talent that raises a whole result raises its parts with it", function()
    local got = convert("forever", { class = "SHAMAN", talents = { [16252] = 5, [16184] = 2, [ANCESTRAL_KNOWLEDGE] = 1 } },
        { stamina = 10, health = 100 }).health
    near(got, (11 * 10 + 100) * 1.04)
    near({ value = got.from[1].value + got.from[2].value }, got.value, "the parts")
end)

test("convert_racial: a race's own percentage counts for that race alone, and with its talents", function()
    near(convert("forever", { race = "Human", class = "PRIEST" }, { spirit = 10 }).spirit, 11)
    near(convert("forever", { race = "Human", class = "PRIEST" }, { spirit = 10 }).manaRegenResting, 11 / 20 * 5)
    near(convert("forever", { race = "Gnome" }, { intellect = 10, mana = 50 }).mana, 200 * 1.05)
    near(convert("forever", { race = "Tauren", class = "HUNTER", talents = { [19255] = 5 } }, { stamina = 10 }).health, 100 * 1.05 * 1.1)
    local orc = convert("forever", {}, { spirit = 10, mana = 50, health = 50 })
    near(orc.spirit, 10)
    near(orc.mana, 50)
    near(orc.health, 50)
    near(convert("retail", { race = "Tauren" }, { stamina = 10 }).health, 100, "Retail's health modifier has it already")
end)

test("convert: item armor is raised alone, and only for the class whose talent it is", function()
    near(convert("forever", { class = "PALADIN", talents = { [20143] = 5 } }, { armor = 100, agility = 10 }).armor, 130)
    near(convert("forever", { class = "WARRIOR", talents = { [20143] = 5 } }, { armor = 100 }).armor, 100)
end)

test("convert: a printed percentage needs no conversion and joins every result it is for", function()
    local got = convert("forever", {}, { hitPercent = 1, hit = 10, rangedHitPercent = 2, spellHitPercent = 3 })
    near(got.hit, 2)
    near(got.rangedHit, 3)
    near(got.spellHit, 4)
    got = convert("forever", {}, { critPercent = 1, meleeCritPercent = 2, physicalCritPercent = 4, rangedCritPercent = 8, spellCritPercent = 16 })
    near(got.crit, 7)
    near(got.rangedCrit, 13)
    near(got.spellCrit, 17)
end)

test("convert: each kind of hit and crit is worth what its own rating index says", function()
    local rates = { [6] = 10, [7] = 20, [8] = 40, [9] = 14, [10] = 28, [11] = 56 }
    local got = convert("forever", { change = function(m)
        m.GetCombatRatingBonusForCombatRatingValue = function(index, value) return value / rates[index] end
    end }, { hit = 40, rangedHit = 40, spellHit = 40, crit = 56, rangedCrit = 56, spellCrit = 56 })
    near(got.hit, 4)
    near(got.rangedHit, 2)
    near(got.spellHit, 1)
    near(got.crit, 4)
    near(got.rangedCrit, 2)
    near(got.spellCrit, 1)
end)

test("convert: weapon skill counts for the weapon you hold, or the one you are looking at", function()
    local who = { links = { [16] = "sword" }, weapons = { sword = 7 } }
    near(convert("forever", who, { skillSwords = 5 }).weaponSkill, 5)
    assertEqual(convert("forever", who, { skillDaggers = 7 }).weaponSkill, nil)
    near(convert("forever", who, { skillDaggers = 7 }, { item = { classID = 2, subClassID = 15 } }).weaponSkill, 7)
end)

test("convert: points in several weapon skills are worth the best one, since each has its own weapon", function()
    local edge = { skillSwords = 7, skillDaggers = 7 }
    local who = { links = { [16] = "sword", [17] = "dagger", [18] = "bow" }, weapons = { sword = 7, dagger = 15, bow = 2 } }
    local got = convert("forever", who, edge).weaponSkill
    near(got, 7, "red under: 14, which no weapon gains")
    assertEqual(#got.from, 1)
    got = convert("forever", who, { skillSwords = 3, skillBows = 5, skillAxes = 9 }).weaponSkill
    near(got, 5)
    assertEqual(got.from[1].key, "skillBows")
end)

test("convert: Retail's own rules: the main attribute alone, mastery's factor, the health factor", function()
    local who = { class = "WARRIOR", spec = 73, role = "TANK", primary = 1, mastery = 1.5, healthFactor = 1.1 }
    local got = convert("retail", who, { strength = 10, agility = 10, mastery = 20, stamina = 10, armor = 50 })
    near(got.attackPower, 20, "Strength's alone")
    near(got.mastery, 3)
    near(got.health, 110)
    near(got.armor, 50, "no armor from Agility")
    assertEqual(got.dodge, nil)
    assertEqual(got.crit, nil)
    who.role, who.primary = "TANK", 2
    -- The Retail function answers a percentage and not a fraction: 50 Agility is 0.025 here.
    near(convert("retail", who, { agility = 10 }).dodge, 0.005)
end)

test("convert_main_unknown: without a specialization the class says which attribute counts", function()
    local ns = character("retail", { class = "HUNTER" })
    local ctx = ns.Context.Get()
    ctx.primary = nil
    local both = ns.Converter.Convert({ strength = 41, agility = 41 }, ctx).attackPower
    local one = ns.Converter.Convert({ agility = 41 }, ctx).attackPower
    assertTrue(one ~= nil and one.value > 0)
    assertEqual(both.value, one.value, "red under: Strength's added to it")
end)
