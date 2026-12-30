-- tests/test_talents.lua — defaults/Talents_Forever.lua: every row whole and sourced, every stat it names real.
local T = _G.RTM_TEST
local NS = T.NS
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local ATTRIBUTES = { strength = true, agility = true, stamina = true, intellect = true, spirit = true }
local WHOLE = { health = true, mana = true, blockValue = true, itemArmor = true }

test("talents: every row has its two links, its ranks and one thing it does", function()
    local build = NS.Talents_Forever.BUILD:gsub("%p", "%%%0")
    for _, row in ipairs(NS.Talents_Forever.ROWS) do
        local at = (row.class or row.race) .. " " .. row.name
        assertTrue((row.class ~= nil) ~= (row.race ~= nil), at .. ": a class or a race")
        assertTrue(row.source:find("^https://wago%.tools/db2/SpellEffect%?build=" .. build) ~= nil, at .. ": source")
        assertTrue(row.source:find("[SpellID]=" .. row.spell, 1, true) ~= nil, at .. ": its own spell")
        local from = row.class and "CurvePoint%?build=" .. build .. "&filter%[CurveID%]=%d+$"
            or "SkillLineAbility%?build=" .. build .. "&filter%[Spell%]=" .. row.spell .. "$"
        assertTrue(row.rankSource:find("^https://wago%.tools/db2/" .. from) ~= nil, at .. ": rank source")
        assertTrue(#row.ranks >= 1 and #row.ranks <= 5, at .. ": ranks")
        for i = 2, #row.ranks do assertTrue(row.ranks[i] > row.ranks[i - 1], at .. ": ranks rise") end
        assertEqual((row.raises ~= nil) ~= (row.turns ~= nil), true, at)
        if row.raises then
            assertTrue(ATTRIBUTES[row.raises] or WHOLE[row.raises], at .. " raises " .. row.raises)
        else
            assertTrue(ATTRIBUTES[row.turns] or row.turns == "regen", at .. " turns " .. row.turns)
            assertTrue(NS.Catalog.Get(row.into) ~= nil, at .. " into " .. row.into)
        end
    end
end)

test("talents: no talent does the same thing twice", function()
    local seen = {}
    for _, row in ipairs(NS.Talents_Forever.ROWS) do
        local key = (row.class or row.race) .. (row.raises or (row.turns .. ">" .. row.into))
        assertTrue(not seen[key], row.name .. ": " .. key)
        seen[key] = true
    end
end)
