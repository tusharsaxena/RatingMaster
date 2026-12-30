-- tests/test_catalog.lua — defaults/Catalog.lua: every row whole, and each stat on the clients that have it.
local T = _G.RTM_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue
local Client = dofile("tests/_kit/mock_client.lua")

-- Runs `fn` as the named client, whichever profile this run loads.
local function as(client, fn)
    Client.apply(M, client)
    local ok, err = pcall(fn)
    Client.apply(M)
    assert(ok, err)
end

local function keys(list)
    local out = {}
    for _, row in ipairs(list) do out[row.key] = true end
    return out
end

test("catalog: every row has a group, a format and a label, and no key is used twice", function()
    local groups, formats, seen = {}, { number = true, percent = true, regen = true, speed = true }, {}
    for _, group in ipairs(NS.Catalog.GROUPS) do groups[group] = true end
    for _, row in ipairs(NS.Catalog.ROWS) do
        assertTrue(groups[row.group], row.key .. ": group " .. tostring(row.group))
        assertTrue(formats[row.format], row.key .. ": format " .. tostring(row.format))
        assertTrue(type(row.label) == "string" and row.label ~= "", row.key .. ": label")
        assertTrue(not seen[row.key], row.key .. " twice")
        seen[row.key] = true
    end
    for _, row in ipairs(NS.Catalog.INPUTS) do
        assertTrue(not seen[row.key], row.key .. " twice")
        for _, key in ipairs(row.gives) do assertTrue(seen[key], row.key .. " gives an unknown " .. key) end
        -- A percentage and the rating it repeats must be for the same results, or a line is dropped that said more.
        for _, key in ipairs(row.repeats and row.gives or {}) do
            local has = false
            for _, stat in ipairs(NS.Catalog.Get(key).stats) do has = has or stat == row.repeats end
            assertTrue(has, row.key .. ": " .. row.repeats .. " is not in " .. key)
        end
    end
end)

test("catalog_clients: a stat is listed on the clients that have it and on no other", function()
    local forever, retail
    as("forever", function() forever = keys(NS.Catalog.List()) end)
    as("retail", function() retail = keys(NS.Catalog.List()) end)
    for _, key in ipairs({ "strength", "agility", "stamina", "intellect", "health", "mana", "armor", "attackPower",
                           "crit", "haste", "dodge", "parry", "block", "weaponDps", "weaponSpeed" }) do
        assertTrue(forever[key] and retail[key], key .. " is on both")
    end
    for _, key in ipairs({ "spirit", "manaRegen", "manaRegenResting", "healthRegen", "hit", "rangedHit", "rangedCrit",
                           "expertise", "weaponSkill", "spellDamage", "fireDamage", "healing", "spellHit",
                           "spellCrit", "spellHaste", "spellPenetration", "defense", "blockValue", "fireResist" }) do
        assertTrue(forever[key] and not retail[key], key .. " is Forever's alone")
    end
    for _, key in ipairs({ "mastery", "versatility", "leech", "avoidance", "speed" }) do
        assertTrue(retail[key] and not forever[key], key .. " is Retail's alone")
    end
end)

test("catalog: Has answers for this client, and no for a key it does not know", function()
    as("retail", function()
        assertEqual(NS.Catalog.Has("spellHit"), false)
        assertEqual(NS.Catalog.Has("mastery"), true)
        assertEqual(NS.Catalog.Has("nothing"), false)
        assertEqual(#NS.Catalog.Inputs(), 0)
    end)
    assertEqual(NS.Catalog.Get("spellHit").format, "percent")
end)
