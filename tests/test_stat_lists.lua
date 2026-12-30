-- tests/test_stat_lists.lua — defaults/StatLists.lua: what each build sees, and that an edited list is honored.
local T = _G.RTM_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue
local character = dofile("tests/character.lua")

local FOREVER = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local RETAIL = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "MONK",
                 "DRUID", "DEMONHUNTER", "EVOKER" }

local function whens(list)
    local out, n = {}, 0
    for _, entry in ipairs(list) do
        assertEqual(out[entry.key], nil, entry.key .. " is listed twice")
        out[entry.key] = entry.when
        if entry.when == "always" then n = n + 1 end
    end
    return out, n
end

-- Every class, tree and main attribute of a client: fn(name, list).
local function each(client, fn)
    local ns = character(client, {})
    local forever = client == "forever"
    for _, class in ipairs(forever and FOREVER or RETAIL) do
        for _, one in ipairs(forever and { 0, 1, 2, 3 } or { 0, 1, 2, 4 }) do
            local ctx = { class = class, build = class .. ":" .. one, tree = forever and one > 0 and one or nil,
                          primary = not forever and one > 0 and one or nil, formulas = forever and {} or nil }
            fn(client .. " " .. ctx.build, ns.StatLists.Default(ctx), ns)
        end
    end
end

test("lists_at_most_eight_always: every class and build, on both clients", function()
    for _, client in ipairs({ "forever", "retail" }) do
        each(client, function(name, list, ns)
            local _, n = whens(list)
            assertTrue(n >= 5 and n <= ns.StatLists.MOST_ALWAYS, name .. ": " .. n)
        end)
    end
end)

test("lists: a list names every result the client has, once, and nothing else", function()
    for _, client in ipairs({ "forever", "retail" }) do
        each(client, function(name, list, ns)
            whens(list)
            assertEqual(#list, #ns.Catalog.List(), name)
            for _, entry in ipairs(list) do assertTrue(ns.Catalog.Has(entry.key), name .. ": " .. entry.key) end
        end)
    end
end)

test("lists: a build sees what it is played for and nothing it cannot use", function()
    local ns = character("forever", {})
    local function of(class, tree) return (whens(ns.StatLists.Default({ class = class, tree = tree, formulas = {} }))) end
    local mage, prot, rogue, druid, priest = of("MAGE", 2), of("WARRIOR", 3), of("ROGUE", 1), of("DRUID", 2), of("PRIEST", 2)
    assertEqual(mage.spellHit, "always")
    assertEqual(mage.attackPower, "never")
    assertEqual(mage.healing, "never")
    assertEqual(mage.fireDamage, "shift")
    assertEqual(mage.shadowDamage, "never")
    assertEqual(prot.defense, "always")
    assertEqual(prot.mana, "never")
    assertEqual(prot.hit, "shift")
    assertEqual(rogue.block, "never")
    assertEqual(druid.weaponDps, "shift", "no weapon hits in a form")
    assertEqual(priest.healing, "always")
end)

test("lists: Retail follows the main attribute, and the class before a specialization is chosen", function()
    local ns = character("retail", {})
    local function of(class, primary) return (whens(ns.StatLists.Default({ class = class, primary = primary }))) end
    assertEqual(of("PALADIN", 4).intellect, "always")
    assertEqual(of("PALADIN", 4).weaponDps, "never")
    assertEqual(of("PALADIN").strength, "always")
    assertEqual(of("PALADIN").intellect, "never")
    assertEqual(of("ROGUE", 2).weaponDps, "always")
end)

test("lists: your own order and choice are used, with what it does not name added after it", function()
    local ns = character("forever", {})
    local ctx = ns.Context.Get()
    ns.db.profile.stats.lists = { [ctx.build] = { { key = "armor", when = "always" }, { key = "health", when = "never" },
        { key = "armor", when = "never" }, { key = "mastery", when = "always" }, { key = "gone", when = "always" } } }
    local list = ns.StatLists.For(ctx)
    assertEqual(list[1].key, "armor")
    assertEqual(list[2].when, "never")
    assertEqual(#list, #ns.Catalog.List(), "Retail's Mastery and an unknown name are left out")
    whens(list)
end)
