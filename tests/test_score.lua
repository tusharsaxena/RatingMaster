-- tests/test_score.lua — modules/Score.lua over core/CompatPawn.lua: the upgrade figure and where it comes from
-- (spec §6.5). The character is tests/character.lua's, Pawn is tests/fake_pawn.lua's.
local T = _G.RTM_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue
local character = dofile("tests/character.lua")
local fakePawn = dofile("tests/fake_pawn.lua")

local function item(link, stats, more)
    local out = { link = link, equipLoc = "INVTYPE_CHEST", classID = 4, subClassID = 1, stats = stats or {}, uncounted = {} }
    for k, v in pairs(more or {}) do out[k] = v end
    return out
end

local function on(client, who, pawn)
    who = who or {}
    if pawn then who.change = function(m) fakePawn(m, pawn) end end
    local ns = character(client, who)
    return ns.Score, ns.Context.Get(), ns
end

-- A fire mage's figure for `new` over `old` by these weights.
local function weighed(weights, new, old, client)
    local Score, ctx = on(client or "forever")
    return Score.Upgrade(new, old, { source = "weights", weights = { [ctx.build] = weights } }, ctx)
end

local function near(got, want) assertTrue(math.abs(got - want) < 0.0001, "expected " .. want .. ", got " .. tostring(got)) end

local MAGE = { ["Mage: Fire"] = { ClassID = 8, SpecID = 2, Provider = "x", ProviderActive = true, shown = true } }
local function pawnOf(values) return { values = values, scales = MAGE, starter = { [2] = "Mage: Fire" } } end
local FIRE = { spec = 63 }

test("score_percent: new less old, over old", function()
    local up = weighed({ intellect = 1, spellHit = 2 }, item("new", { intellect = 11, spellHit = 5 }), { item("old", { intellect = 20 }) })
    assertEqual(up.kind, "up")
    near(up.percent, 5)
    assertEqual(up.source, "weights")
    local down = weighed({ intellect = 1 }, item("new", { intellect = 15 }), { item("old", { intellect = 20 }) })
    assertEqual(down.kind, "down")
    near(down.percent, 25)
    local same = weighed({ intellect = 1 }, item("new", { intellect = 10000 }), { item("old", { intellect = 10001 }) })
    assertEqual(same.kind, "same", "a change that reads as 0.0% is no change")
    -- Both hands come off for a two-hander.
    local hands = weighed({ stamina = 1 }, item("new", { stamina = 30 }), { item("a", { stamina = 12 }), item("b", { stamina = 8 }) })
    near(hands.percent, 50)
end)

test("score_zero_old_value: no percentage without something to take it of", function()
    local new = item("new", { intellect = 10 })
    local up = weighed({ intellect = 1 }, new, { item("old", { armor = 90 }) })
    assertEqual(up.kind, "up")
    assertEqual(up.percent, nil)
    up = weighed({ intellect = 1, armor = -1 }, new, { item("old", { armor = 90 }) })
    assertEqual(up.kind, "up")
    assertEqual(up.percent, nil)
    -- red under: "No change" for two trinkets the weights know nothing about
    assertEqual(weighed({ intellect = 1 }, item("a", {}), { item("b", {}) }), nil)
end)

test("score_empty_slot: an empty slot has its own word, and only where a figure would be shown", function()
    local got = weighed({ intellect = 1 }, item("new", { intellect = 10 }), {})
    assertEqual(got.kind, "empty")
    assertEqual(got.percent, nil)
    local Score, ctx = on("forever")
    assertEqual(Score.Upgrade(item("new"), {}, { source = "auto", weights = {} }, ctx), nil)
    assertEqual(Score.Upgrade(item("new"), {}, { source = "off", weights = { [ctx.build] = { armor = 1 } } }, ctx), nil)
end)

test("score_pawn_enchanted: Pawn's value counts the enchant and gems", function()
    local Score, ctx = on("retail", FIRE, pawnOf({ new = { ["Mage: Fire"] = { 120, 90 } }, old = { ["Mage: Fire"] = { 100, 100 } } }))
    local got = Score.Upgrade(item("new"), { item("old") }, { source = "pawn" }, ctx)
    assertEqual(got.kind, "up", "red under: the value without the enchant, 10% down")
    near(got.percent, 20)
    assertEqual(got.source, "pawn")
end)

test("score: the Pawn scale is the one you show for your specialization or tree, your own first", function()
    local pawn = pawnOf({ new = { Mine = { 30, 30 }, ["Mage: Fire"] = { 10, 10 } }, old = { Mine = { 20, 20 }, ["Mage: Fire"] = { 10, 10 } } })
    pawn.scales = { Mine = { ClassID = 8, SpecID = 2, shown = true }, ["Mage: Fire"] = MAGE["Mage: Fire"],
                    ["Mage: Frost"] = { ClassID = 8, SpecID = 3, Provider = "x", ProviderActive = true, shown = true } }
    local Score, ctx = on("retail", FIRE, pawn)
    near(Score.Upgrade(item("new"), { item("old") }, {}, ctx).percent, 50)
    -- WoW Forever has trees instead, and a character with no points yet is valued on the class's best fit.
    pawn = pawnOf({ new = { ["Mage: Frost"] = { 12, 12 }, ["Mage: Fire"] = { 9, 9 } }, old = { ["Mage: Frost"] = { 10, 10 } } })
    pawn.scales = { ["Mage: Fire"] = MAGE["Mage: Fire"],
                    ["Mage: Frost"] = { ClassID = 8, SpecID = 3, Provider = "x", ProviderActive = true, shown = false } }
    pawn.starter[3] = "Mage: Frost"
    Score, ctx = on("forever", { level = 1 }, pawn)
    assertEqual(ctx.tree, nil)
    near(Score.Upgrade(item("new"), { item("old") }, {}, ctx).percent, 20)
    ctx.tree = 3
    near(Score.Upgrade(item("new"), { item("old") }, {}, ctx).percent, 20)
end)

test("score_pawn_not_ready_nil: no figure while Pawn starts up or has not read an item, and it says to ask again", function()
    local pawn = pawnOf({ new = { ["Mage: Fire"] = { 120, 120 } } })
    pawn.loading = true
    local Score, ctx = on("retail", FIRE, pawn)
    local own = { source = "auto", weights = { [ctx.build] = { stamina = 1 } } }
    local new, old = item("new", { stamina = 5 }), item("old", { stamina = 4 })
    local got, why = Score.Upgrade(new, { old }, own, ctx)
    assertEqual(got, nil, "red under: your own weights for a moment, then Pawn's")
    assertEqual(why, "pending")
    pawn.loading = false
    got, why = Score.Upgrade(new, { old }, own, ctx)
    assertEqual(got, nil)
    assertEqual(why, "pending")
end)

test("score_pawn_no_stats_is_zero: to Pawn too, an item with nothing but a use or proc effect is worth nothing", function()
    local Score, ctx = on("retail", FIRE, pawnOf({ new = { ["Mage: Fire"] = { 120, 120 } } }))
    local cfg, new, blank = { source = "pawn" }, item("new", { intellect = 5 }), item("blank")
    local got, why = Score.Upgrade(new, { blank }, cfg, ctx)
    assertEqual(got and got.kind, "up", "red under: no figure, because Pawn keeps nothing for an item without stats")
    assertEqual(got.percent, nil)
    assertEqual(why, nil)
    got = Score.Upgrade(blank, { new }, cfg, ctx)
    assertEqual(got and got.kind, "down")
    near(got.percent, 100)
    got, why = Score.Upgrade(blank, { item("other") }, cfg, ctx)
    assertEqual(got, nil, "nothing against nothing says nothing")
    assertEqual(why, nil, "and asking again would never end")
    -- An item with stats that Pawn has not read yet is still waited for.
    assertEqual(select(2, Score.Upgrade(blank, { item("late", { intellect = 4 }) }, cfg, ctx)), "pending")
end)

test("score: an error of Pawn's is no figure, and never ours", function()
    local Score, ctx = on("retail", { spec = 63 }, nil)
    local ns = select(3, on("retail", { spec = 63, change = nil }, pawnOf({ new = {}, old = {} })))
    assertEqual(Score.Upgrade(item("new"), { item("old") }, { source = "pawn" }, ctx), nil, "no Pawn at all")
    ns.Compat.Resolve = (function(real) return function(name)
        if name == "PawnGetSingleValueFromItem" then return function() error("planted") end end
        return real(name)
    end end)(ns.Compat.Resolve)
    local ok, got = pcall(ns.Score.Upgrade, item("new", { armor = 1 }), { item("old") }, { source = "pawn" }, ns.Context.Get())
    assertTrue(ok, tostring(got))
    assertEqual(got, nil)
end)

test("score_auto_order: Pawn first, then your weights, then nothing", function()
    local values = { new = { ["Mage: Fire"] = { 11, 11 } }, old = { ["Mage: Fire"] = { 10, 10 } } }
    local new, old = item("new", { stamina = 3 }), item("old", { stamina = 2 })
    local Score, ctx = on("retail", FIRE, pawnOf(values))
    local weights = { [ctx.build] = { stamina = 1 } }
    local function source(which) local got = Score.Upgrade(new, { old }, { source = which, weights = weights }, ctx) return got and got.source end
    assertEqual(source("auto"), "pawn")
    assertEqual(source("weights"), "weights")
    assertEqual(source("off"), nil)
    -- Pawn has no scale for you: Automatic goes on to yours, and "Pawn" alone does not.
    local none = pawnOf(values)
    none.scales, none.starter = {}, nil
    Score, ctx = on("retail", FIRE, none)
    assertEqual(source("auto"), "weights")
    assertEqual(source("pawn"), nil)
    Score, ctx = on("retail", FIRE)
    assertEqual(source("auto"), "weights")
    weights = { ["MAGE:64"] = { stamina = 1 } }
    assertEqual(source("auto"), nil, "another specialization's weights are not yours")
end)

test("score: every stat the reader knows can be weighed, each on its own", function()
    local Score, ctx, ns = on("forever")
    local seen = {}
    for _, row in ipairs(Score.Keys()) do
        assertTrue(type(row.label) == "string" and not seen[row.key], row.key)
        seen[row.key] = true
    end
    for _, row in ipairs(ns.Catalog.List()) do
        if #row.stats > 0 then assertTrue(seen[row.key], row.key .. " cannot be weighed") end
    end
    local function worth(weights, stats, more)
        local got = Score.Upgrade(item("n", stats, more), { item("o", { spirit = 100 }) },
            { source = "weights", weights = { [ctx.build] = (function() weights.spirit = 1 return weights end)() } }, ctx)
        return got.kind == "down" and 100 - got.percent or 100 + got.percent
    end
    -- 1% spell haste printed as a percentage is the 10 rating that gives it.
    near(worth({ spellHaste = 3 }, { hastePercent = 1 }), 30)
    near(worth({ weaponSkill = 5 }, { skillDaggers = 4 }), 0)
    near(worth({ weaponSkill = 5 }, { skillDaggers = 4 }, { classID = 2, subClassID = 15 }), 20)
    near(worth({ rangedDps = 2, meleeDps = 1 }, { weaponDps = 30 }, { equipLoc = "INVTYPE_RANGED" }), 60)
    near(worth({ rangedDps = 2, meleeDps = 1 }, { weaponDps = 30 }, { equipLoc = "INVTYPE_WEAPON" }), 30)
    near(worth({ attackPower = 1, rangedAttackPower = 2 }, { attackPower = 10, rangedAttackPower = 10 }), 30)
end)

test("score: a second weapon's damage and points in a second weapon skill are not added to your weights", function()
    local function arm(link, equipLoc, kind, stats) return item(link, stats, { equipLoc = equipLoc, classID = 2, subClassID = kind }) end
    local worn = { arm("main", "INVTYPE_WEAPON", 7, { weaponDps = 50, strength = 5 }), arm("off", "INVTYPE_WEAPON", 7, { weaponDps = 50, strength = 5 }) }
    local new = arm("two", "INVTYPE_2HWEAPON", 8, { weaponDps = 65 })
    local got = weighed({ weaponDps = 1 }, new, worn)
    assertEqual(got.kind, "up", "red under: 65 against 100, beside a row that says +15")
    near(got.percent, 30)
    got = weighed({ meleeDps = 1 }, new, worn)
    near(got.percent, 30)
    near(weighed({ strength = 1 }, item("n", { strength = 15 }), worn).percent, 50)
    local Score, ctx = on("forever", { links = { [16] = "sword", [17] = "dagger" }, weapons = { sword = 7, dagger = 15 } })
    got = Score.Upgrade(item("gloves", { skillSwords = 7, skillDaggers = 7 }), { item("old", { skillSwords = 7 }) },
        { source = "weights", weights = { [ctx.build] = { weaponSkill = 1 } } }, ctx)
    assertEqual(got.kind, "same", "red under: the gloves weighed once for each weapon")
end)

test("score_import_spell_power_and_hit: a Pawn string brings the stats LibKa0s's own reader drops", function()
    local Score = on("forever")
    local got = Score.ParseImport('( Pawn: v1: "Fire: raid": Class=Mage, Intellect=0.4, SpellPower=1, SpellHitRating=1.5, HitRating=0.2, '
        .. 'SpellCritRating=0, FireSpellDamage=.9, ResilienceRating=0.2, IsStaff=X )')
    assertEqual(got.name, "Fire: raid")
    assertEqual(got.weights.intellect, 0.4)
    assertEqual(got.weights.spellHit, 1.5)
    assertEqual(got.weights.hit, nil, "plain hit is worth its Spell hit weight already")
    assertEqual(got.weights.fireDamage, 0.9)
    assertEqual(got.weights.spellCrit, nil)
    -- 10 spell power is 10 damage and 10 healing, and must be worth 10 in all.
    near(got.weights.spellDamage + got.weights.healing, 1)
    assertEqual(table.concat(got.skipped, " "), "IsStaff ResilienceRating")
end)

test("score: a Pawn stat that is several weights here keeps its worth", function()
    local Score = on("forever")
    local function weights(body) return Score.ParseImport('(Pawn:v1:"x":' .. body .. ')').weights end
    local hunter = weights("Ap=0.43,Rap=0.43")
    assertEqual(hunter.rangedAttackPower, 0.43)
    assertEqual(hunter.attackPower, nil, "red under: attack power worth twice its weight")
    assertEqual(weights("Ap=0.5").attackPower, 0.5)
    local both = weights("SpellPower=1,SpellDamage=1")
    assertEqual(both.spellDamage, 1)
    assertEqual(both.healing, nil)
    local resist = weights("AllResist=0.2,FireResist=0.1")
    near(resist.fireResist, 0.12)
    near(resist.arcaneResist, 0.02)
end)

test("score_import_plain_hit_once: a scale with a plain and a spell weight values the same points once", function()
    local Score, ctx = on("forever")
    local plain = { hit = 10, rangedHit = 10, spellHit = 10 }
    local crit = { crit = 14, rangedCrit = 14, spellCrit = 14 }
    local function worth(body, stats)
        local weights = Score.ParseImport('(Pawn:v1:"x":Armor=1,' .. body .. ')').weights
        local got = Score.Upgrade(item("n", stats), { item("o", { armor = 1 }) }, { source = "weights", weights = { [ctx.build] = weights } }, ctx)
        return got.kind == "down" and 1 - got.percent / 100 or 1 + (got.percent or 0) / 100
    end
    near(worth("HitRating=1,SpellHitRating=1", plain), 10, "red under: 20")
    near(worth("HitRating=2,SpellHitRating=0.5", plain), 20)
    near(worth("HitRating=0.2,SpellHitRating=1.5", plain), 15)
    near(worth("HitRating=1", plain), 10)
    near(worth("SpellHitRating=1", plain), 10)
    near(worth("HitRating=1,SpellHitRating=1", { hitPercent = 1 }), 10)
    near(worth("HitRating=2,SpellHitRating=0.5", { spellHit = 10 }), 5)
    near(worth("CritRating=1,SpellCritRating=1", crit), 14)
    near(worth("CritRating=1", crit), 14)
    near(worth("HasteRating=1,SpellHasteRating=1", { haste = 10, spellHaste = 10 }), 10)
    -- Weights of your own add up: Hit and Spell hit are two things you asked for.
    near(weighed({ hit = 1, spellHit = 1, armor = 1 }, item("n", plain), { item("o", { armor = 10 }) }).percent, 100)
    -- A weight below zero is kept.
    assertEqual(Score.ParseImport('(Pawn:v1:"x":HitRating=-1)').weights.hit, -1)
    assertEqual(on("retail").ParseImport('(Pawn:v1:"x":CritRating=1,HasteRating=2)').weights.crit, 1)
end)

test("score: a string that is no scale says why, and Retail leaves out what it does not have", function()
    local Score = on("retail")
    for text, why in pairs({ ["  "] = "empty", ["hello"] = "format", ['( Pawn: v2: "x": Stamina=1 )'] = "format",
                             ['( Pawn: v1: "x": SpellHitRating=1, SpellPower=2 )'] = "noStats", ['( Pawn: v1: "x": )'] = "noStats" }) do
        local got, said = Score.ParseImport(text)
        assertEqual(got, nil)
        assertEqual(said, why, text)
    end
    local before = { ["MAGE:63"] = { stamina = 1 }, ["MAGE:64"] = { stamina = 2 } }
    local after, parsed = Score.ImportInto(before, "MAGE:63", '( Pawn: v1: "x": MasteryRating=2, SpellPower=1 )')
    assertEqual(after["MAGE:63"].mastery, 2)
    assertEqual(after["MAGE:63"].stamina, nil)
    assertEqual(after["MAGE:64"].stamina, 2)
    assertEqual(before["MAGE:63"].stamina, 1)
    assertEqual(parsed.skipped[1], "SpellPower")
    assertEqual(select(2, Score.ImportInto(before, "MAGE:63", "no")), "format")
end)

test("score_main_attribute: a Retail gem read as every main attribute is weighed once, as yours", function()
    local all = { strength = 1, agility = 1, intellect = 1 }
    local gem = { strength = 32, agility = 232, intellect = 32 }            -- 200 Agility and "+32 Primary Stat"
    for _, primary in ipairs({ 2, false }) do                               -- by its specialization, and by its class
        local Score, ctx = on("retail", { class = "HUNTER", spec = 253, primary = primary or nil })
        local up = Score.Upgrade(item("new", gem), { item("old", { agility = 200 }) },
            { source = "weights", weights = { [ctx.build] = all } }, ctx)
        -- red under: 48%, the gem counted three times
        near(up.percent, 16)
    end
    -- On WoW Forever each attribute does something.
    near(weighed(all, item("new", gem), { item("old", { agility = 200 }) }).percent, 48)
end)

test("score_for_pawn: points two of Pawn's parts share go over once, and what is left under its own name", function()
    local ns = character("forever", {})
    local out = ns.Score.ForPawn({ attackPower = 10, rangedAttackPower = 15 })
    -- red under: each sent whole when the amounts differ, which counts 10 twice for a hunter
    assertEqual(out.Ap, 10)
    assertEqual(out.Rap, 5)
    out = ns.Score.ForPawn({ attackPower = 15, rangedAttackPower = 10 })
    assertEqual(out.Ap, 15)
    assertEqual(out.Rap, nil)
end)
