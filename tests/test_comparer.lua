-- tests/test_comparer.lua — modules/Comparer.lua: an item against what you wear, one case per slot rule (spec §5).
-- Each case names its client, so both are covered whichever profile this run loads. The character is
-- tests/character.lua's.
local T = _G.RTM_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue
local character = dofile("tests/character.lua")

local AXE, STAFF, MACE2H, SWORD, DAGGER, BOW, WAND = 0, 10, 5, 7, 15, 2, 19
local PLATE, SHIELD = 4, 6

local function gear(name, equipLoc, stats, more)
    local item = { link = name, equipLoc = equipLoc, classID = 4, subClassID = 0, stats = stats or {}, uncounted = {} }
    for k, v in pairs(more or {}) do item[k] = v end
    return item
end

local function weapon(name, equipLoc, kind, stats)
    return gear(name, equipLoc, stats, { classID = 2, subClassID = kind })
end

-- Compare(item) on a character who wears `worn`, { [slot] = Item }. `unique` is { [link] = { returns } }.
local function compare(client, who, item, worn, opts)
    who.links = {}
    for slot, have in pairs(worn) do who.links[slot] = have.link end
    local change = who.change
    who.change = function(m)
        m.C_Item.GetItemInfoInstant = function(link) return who.ids and who.ids[link] or link:len() * 1000 + link:byte() end
        m.C_Item.GetItemUniquenessByID = function(link) return unpack(who.unique and who.unique[link] or { false }) end
        if change then change(m) end
    end
    local ns = character(client, who)
    local got, why = ns.Comparer.Compare(item, worn, ns.Context.Get(), opts)
    return got, why, ns
end

local function row(got, index, key, total, change)
    local have = got.columns[index].rows[key]
    assertTrue(have ~= nil, key .. " is missing")
    assertTrue(math.abs(have.total - total) < 0.0001, key .. " total " .. have.total)
    assertTrue(math.abs(have.change - change) < 0.0001, key .. " change " .. have.change)
end

local function shape(got) return got.mode .. " " .. got.against .. " " .. #got.columns .. " " .. table.concat(got.notes, ",") end

test("compare_single: against the item in that slot, stat by stat", function()
    local got = compare("forever", {}, gear("new", "INVTYPE_ROBE", { intellect = 13, armor = 92, spellHit = 16 }),
        { [5] = gear("old", "INVTYPE_CHEST", { intellect = 10, armor = 92, stamina = 5 }) })
    assertEqual(shape(got), "single chest 1 ")
    row(got, 1, "mana", 195, 45)
    row(got, 1, "spellHit", 1.6, 1.6)
    row(got, 1, "health", 0, -50)                          -- red under: only the new item's stats walked
    assertEqual(got.columns[1].rows.armor.change, 0)
    assertEqual(got.columns[1].rows.healing, nil, "a stat neither has is left out")
    assertEqual(got.columns[1].slot, 5)
    assertEqual(got.columns[1].off[1].link, "old")
    assertEqual(got.columns[1].result.mana.from[1].amount, 13)
end)

test("compare: a curve is read where the swap lands on it, not on top of both items", function()
    -- 1000 rating with the old item's 200 in it: the new one's 200 go where the old ones were.
    local function curve(points) return math.min(points, 1000) / 50 + math.max(0, points - 1000) / 100 end
    local got = compare("retail", { ratings = { [9] = 1000 }, curve = curve },
        gear("new", "INVTYPE_HEAD", { crit = 200 }), { [1] = gear("old", "INVTYPE_HEAD", { crit = 200 }) })
    row(got, 1, "crit", 4, 0)
end)

test("compare_rings_two_columns: one column against each ring you wear", function()
    local got = compare("forever", {}, gear("new", "INVTYPE_FINGER", { stamina = 10 }),
        { [11] = gear("a", "INVTYPE_FINGER", { stamina = 4 }), [12] = gear("b", "INVTYPE_FINGER", { armor = 30 }) })
    assertEqual(shape(got), "pair finger 2 ")
    assertEqual(got.columns[1].slot, 11)
    assertEqual(got.columns[2].slot, 12)
    row(got, 1, "health", 100, 60)
    row(got, 2, "health", 100, 100)
    row(got, 2, "armor", 0, -30)
    assertEqual(got.columns[1].rows.armor, nil)
end)

test("compare_trinkets: the same for trinkets, and a free slot is the one it goes in", function()
    local a, b = gear("a", "INVTYPE_TRINKET", { stamina = 4 }), gear("b", "INVTYPE_TRINKET", {})
    local new = gear("new", "INVTYPE_TRINKET", { stamina = 10 })
    assertEqual(shape(compare("retail", {}, new, { [13] = a, [14] = b })), "pair trinket 2 ")
    local got = compare("retail", {}, new, { [13] = a })
    assertEqual(shape(got), "empty trinket 1 ")
    assertEqual(got.columns[1].slot, 14)
end)

test("compare_dual_wield: a one-hander has two places only if your off hand takes a weapon", function()
    local worn = { [16] = weapon("main", "INVTYPE_WEAPON", SWORD, { attackPower = 10 }),
                   [17] = weapon("off", "INVTYPE_WEAPONOFFHAND", SWORD, { attackPower = 4 }) }
    local new = weapon("new", "INVTYPE_WEAPON", SWORD, { attackPower = 20 })
    local got = compare("forever", { class = "ROGUE", dualWield = true }, new, worn)
    assertEqual(shape(got), "pair weapons 2 ")
    row(got, 1, "attackPower", 20, 10)
    row(got, 2, "attackPower", 20, 16)
    worn[17] = gear("shield", "INVTYPE_SHIELD", {}, { subClassID = SHIELD })
    assertEqual(shape(compare("forever", { class = "PALADIN" }, new, worn)), "single mainHand 1 ")
    -- red under: the sword against the shield, "Best swap: your off hand" by a thousand percent
    got = compare("forever", { class = "WARRIOR", dualWield = true }, new, worn)
    assertEqual(shape(got), "single mainHand 1 ", "with a shield up you fight with one weapon")
    worn[17] = nil
    got = compare("forever", { class = "ROGUE", dualWield = true }, new, worn)
    assertEqual(shape(got), "empty offHand 1 ")
    -- A weapon for one hand alone has one place.
    new.equipLoc = "INVTYPE_WEAPONMAINHAND"
    assertEqual(shape(compare("forever", { class = "ROGUE", dualWield = true }, new, worn)), "single mainHand 1 ")
    -- The client has no such function: holding a second weapon answers it.
    new.equipLoc = "INVTYPE_WEAPON"
    worn[17] = weapon("off", "INVTYPE_WEAPON", SWORD)
    got = compare("forever", { class = "ROGUE", change = function(m) m.CanDualWield = nil end }, new, worn)
    assertEqual(got.mode, "pair")
end)

test("compare_twohand_vs_both: a two-hander is weighed against main hand and off hand together", function()
    local new = weapon("staff", "INVTYPE_2HWEAPON", STAFF, { stamina = 20, weaponDps = 60, weaponSpeed = 3 })
    local worn = { [16] = weapon("dagger", "INVTYPE_WEAPONMAINHAND", DAGGER, { stamina = 8, weaponDps = 40, weaponSpeed = 1.8 }),
                   [17] = gear("orb", "INVTYPE_HOLDABLE", { stamina = 6, spellDamage = 9 }) }
    local got = compare("forever", {}, new, worn)
    assertEqual(shape(got), "hands bothHands 1 ")
    assertEqual(#got.columns[1].off, 2)
    row(got, 1, "health", 200, 60)
    row(got, 1, "spellDamage", 0, -9)
    row(got, 1, "weaponDps", 60, 20)
    -- One hand empty: there is one item to give up.
    assertEqual(shape(compare("forever", {}, new, { [16] = worn[16] })), "single mainHand 1 ")
    got = compare("forever", {}, new, { [17] = worn[17] })
    assertEqual(shape(got), "single offHand 1 ")
    assertEqual(got.columns[1].slot, 16)
    assertEqual(shape(compare("forever", {}, new, {})), "empty mainHand 1 ")
end)

test("compare: with two weapons coming off, damage and speed are your main hand's, and a note says so", function()
    local got = compare("forever", { class = "WARRIOR", dualWield = true },
        weapon("maul", "INVTYPE_2HWEAPON", MACE2H, { weaponDps = 60, weaponSpeed = 3.5, attackPower = 30 }),
        { [16] = weapon("a", "INVTYPE_WEAPON", AXE, { weaponDps = 40, weaponSpeed = 2.6, attackPower = 5 }),
          [17] = weapon("b", "INVTYPE_WEAPON", AXE, { weaponDps = 38, weaponSpeed = 1.8, attackPower = 7 }) })
    assertEqual(shape(got), "hands bothHands 1 weaponAgainstMainHand")
    row(got, 1, "weaponDps", 60, 20)
    row(got, 1, "weaponSpeed", 3.5, 0.9)                   -- red under: 2.6 + 1.8 taken for a speed
    row(got, 1, "attackPower", 30, 18)
end)

test("compare_onehand_vs_twohand_note: either hand against a two-hander says which hand it empties", function()
    local worn = { [16] = weapon("staff", "INVTYPE_2HWEAPON", STAFF, { stamina = 20 }) }
    local got = compare("forever", { dualWield = true }, weapon("wand", "INVTYPE_WEAPON", DAGGER, { stamina = 5 }), worn)
    assertEqual(shape(got), "single twoHand 1 leavesOffhandEmpty")
    row(got, 1, "health", 50, -150)
    got = compare("forever", {}, gear("orb", "INVTYPE_HOLDABLE", { stamina = 5 }), worn)
    assertEqual(shape(got), "single twoHand 1 leavesMainhandEmpty")
    assertEqual(got.columns[1].slot, 17)
    row(got, 1, "health", 50, -150)                        -- red under: the off hand slot called empty
end)

test("compare: Titan's Grip makes a two-hander one of two", function()
    local new = weapon("new", "INVTYPE_2HWEAPON", MACE2H)
    local worn = { [16] = weapon("a", "INVTYPE_2HWEAPON", MACE2H), [17] = weapon("b", "INVTYPE_2HWEAPON", MACE2H) }
    local fury = { class = "WARRIOR", spec = 72, dualWield = true }
    assertEqual(shape(compare("retail", fury, new, worn)), "pair weapons 2 ")
    fury.spec = 71
    assertEqual(compare("retail", fury, new, worn).mode, "hands")
end)

test("compare: a bow is held in both hands on Retail and has its own slot on WoW Forever", function()
    local bow = weapon("bow", "INVTYPE_RANGED", BOW)
    local worn = { [16] = weapon("a", "INVTYPE_WEAPON", SWORD), [17] = weapon("b", "INVTYPE_WEAPON", SWORD) }
    assertEqual(compare("retail", { class = "HUNTER" }, bow, worn).mode, "hands")
    assertEqual(shape(compare("forever", { class = "HUNTER" }, bow, worn)), "empty ranged 1 ")
    -- A wand needs one hand.
    local wand = weapon("wand", "INVTYPE_RANGEDRIGHT", WAND)
    worn = { [16] = weapon("a", "INVTYPE_WEAPON", DAGGER), [17] = gear("orb", "INVTYPE_HOLDABLE") }
    assertEqual(shape(compare("retail", {}, wand, worn)), "single mainHand 1 ")
end)

test("compare_empty: nothing comes off, so the change is the total", function()
    local got = compare("forever", {}, gear("new", "INVTYPE_NECK", { stamina = 10, spellHit = 8 }), {})
    assertEqual(shape(got), "empty neck 1 ")
    assertEqual(#got.columns[1].off, 0)
    for key, have in pairs(got.columns[1].rows) do assertEqual(have.change, have.total, key) end
    row(got, 1, "health", 100, 100)
end)

test("compare_worn_item: an item you wear has totals and no change", function()
    local ring = gear("ring", "INVTYPE_FINGER", { stamina = 10 })
    local got = compare("forever", {}, ring, { [11] = gear("a", "INVTYPE_FINGER", {}), [12] = ring },
        { score = function() error("nothing to score") end })
    assertEqual(shape(got), "worn finger 1 ")
    assertEqual(got.columns[1].slot, 12)
    assertEqual(got.columns[1].rows.health.total, 100)
    assertEqual(got.columns[1].rows.health.change, nil)
end)

test("compare_unusable_nil: an item your class can never use, and nothing hidden that it can", function()
    local function answers(client, class, item) return (compare(client, { class = class }, item, {})) ~= nil end
    local plate = gear("plate", "INVTYPE_CHEST", {}, { subClassID = PLATE })
    assertEqual(answers("forever", "MAGE", plate), false)
    assertEqual(answers("retail", "MAGE", plate), false)
    assertEqual(answers("forever", "PALADIN", plate), true)
    assertEqual(answers("retail", "DEATHKNIGHT", plate), true)
    -- The clients differ: a rogue may learn axes on WoW Forever, and a shaman has no swords.
    assertEqual(answers("forever", "ROGUE", weapon("axe", "INVTYPE_WEAPON", AXE)), true)
    assertEqual(answers("forever", "SHAMAN", weapon("sword", "INVTYPE_WEAPON", SWORD)), false)
    assertEqual(answers("forever", "MAGE", weapon("sword", "INVTYPE_WEAPONOFFHAND", SWORD)), false)
    assertEqual(answers("forever", "MAGE", gear("cloak", "INVTYPE_CLOAK", {}, { subClassID = 1 })), true)
    assertEqual(answers("retail", "MAGE", gear("odd", "INVTYPE_CHEST", {}, { subClassID = 99 })), true)
    assertEqual(answers("forever", "MAGE", gear("robe", "INVTYPE_ROBE", {}, { barred = true })), false)
    local got, why, ns = compare("forever", { class = "MAGE" }, plate, {})
    assertEqual(got, nil)
    assertEqual(why, nil)
    assertEqual(ns.Comparer.Slots(plate, ns.Context.Get()), nil)
end)

test("compare_unique_equipped: a unique item goes only where its twin is", function()
    local a, b = gear("a", "INVTYPE_FINGER", {}), gear("twin", "INVTYPE_FINGER", { stamina = 4 })
    local new = gear("better", "INVTYPE_FINGER", { stamina = 10 })
    local who = { ids = { twin = 7, better = 7, a = 8 }, unique = { twin = { true }, better = { true }, a = { true } } }
    local got = compare("forever", who, new, { [11] = a, [12] = b })
    assertEqual(shape(got), "single finger 1 ")
    assertEqual(got.columns[1].slot, 12)
    row(got, 1, "health", 100, 60)
    -- Not even a free slot takes a second one.
    assertEqual(compare("forever", who, new, { [12] = b }).columns[1].slot, 12)
    -- The same item, not unique: either place.
    who.unique = nil
    assertEqual(compare("forever", who, new, { [11] = a, [12] = b }).mode, "pair")
    -- Two items of a kind you may wear one of; a kind of two leaves both places open.
    who = { unique = { better = { false, "Rare", 1, 33 }, a = { false, "Rare", 1, 33 }, twin = { false } } }
    got = compare("retail", who, new, { [11] = a, [12] = b })
    assertEqual(shape(got), "single finger 1 ")
    assertEqual(got.columns[1].slot, 11)
    who.unique.better[3], who.unique.a[3] = 2, 2
    assertEqual(compare("retail", who, new, { [11] = a, [12] = b }).mode, "pair")
    -- A client without the function says nothing about it.
    who.change = function(m) m.C_Item.GetItemUniquenessByID, m.C_Item.GetItemInfoInstant = nil, nil end
    assertEqual(compare("retail", who, new, { [11] = a, [12] = b }).mode, "pair")
end)

local function setPiece(name, equipLoc, worn, bonuses)
    local item = gear(name, equipLoc, {}, { set = { id = 421, name = "Garb", worn = worn, total = 8 } })
    for i, text in ipairs(bonuses) do item.uncounted[i] = { kind = "set", text = text, active = text:sub(1, 1) ~= "(" } end
    return item
end

local function lost(got)
    local out = {}
    for i, bonus in ipairs(got.columns[1].broken) do out[i] = bonus.text .. (bonus.sure and "!" or "?") end
    return table.concat(out, " ")
end

test("compare_broken_set_noted: a set bonus the swap takes away is listed, and only that one", function()
    local new = gear("new", "INVTYPE_HEAD")
    local function against(worn, bonuses, item) return lost(compare("forever", {}, item or new, { [1] = setPiece("old", "INVTYPE_HEAD", worn, bonuses) })) end
    assertEqual(against(2, { "Set: two", "(4) Set: four" }), "Set: two!")
    -- Three worn: the bonus may need two or three, so it is only at risk.
    assertEqual(against(3, { "Set: two", "(4) Set: four" }), "Set: two?")
    -- Three worn and two bonuses: the last needs all three, the first is safe.
    assertEqual(against(3, { "Set: two", "Set: three" }), "Set: three!")
    assertEqual(against(1, { "(2) Set: two" }), "")
    assertEqual(against(2, { "Set: two" }, setPiece("other", "INVTYPE_HEAD", 2, {})), "", "another piece of the set")
end)

test("compare: a two-hander that takes off two pieces of a set counts both, once", function()
    local main = setPiece("a", "INVTYPE_WEAPON", 2, { "Set: two" })
    local off = setPiece("b", "INVTYPE_HOLDABLE", 2, { "Set: two" })
    main.classID, main.subClassID = 2, DAGGER
    assertEqual(lost(compare("forever", {}, weapon("staff", "INVTYPE_2HWEAPON", STAFF), { [16] = main, [17] = off })), "Set: two!")
end)

test("compare_best_needs_score: no figure, no recommendation", function()
    local a, b = gear("a", "INVTYPE_FINGER"), gear("b", "INVTYPE_FINGER")
    local new, worn = gear("new", "INVTYPE_FINGER"), { [11] = a, [12] = b }
    assertEqual(compare("forever", {}, new, worn).best, nil)
    local function best(first, second)
        local got = compare("forever", {}, new, worn, { score = function(item, off)
            assertEqual(item, new)
            return off[1] == a and first or second
        end })
        assertEqual(got.columns[1].upgrade, first)
        return got.best
    end
    assertEqual(best({ kind = "up", percent = 2 }, { kind = "up", percent = 5 }), 2)
    assertEqual(best({ kind = "down", percent = 3 }, { kind = "down", percent = 9 }), 1)
    assertEqual(best({ kind = "same" }, { kind = "down", percent = 1 }), 1)
    assertEqual(best({ kind = "up", percent = 2 }, { kind = "up", percent = 2 }), nil)
    assertEqual(best({ kind = "up", percent = 2 }, nil), nil, "one figure is not a comparison")
    -- No percentage: what comes off is worth nothing or less, so it is the one to replace.
    assertEqual(best({ kind = "up", percent = 2 }, { kind = "up" }), 2)
    assertEqual(best({ kind = "down" }, { kind = "down", percent = 150 }), 1)
    assertEqual(best({ kind = "up" }, { kind = "up" }), nil)
end)

test("compare: a slot whose item could not be read is pending, never empty", function()
    local ns = character("forever", { links = { [5] = "|Hitem:1|h" } })
    local ctx, robe = ns.Context.Get(), gear("new", "INVTYPE_ROBE")
    local got, why = ns.Comparer.Compare(robe, {}, ctx)
    assertEqual(got, nil)
    assertEqual(why, "pending")
    assertEqual(table.concat(ns.Comparer.Slots(robe, ctx), ","), "5")
    assertEqual(table.concat(ns.Comparer.Slots(gear("orb", "INVTYPE_HOLDABLE"), ctx), ","), "16,17")
end)
