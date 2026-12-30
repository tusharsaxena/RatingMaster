-- tests/test_context.lua — modules/Context.lua: when your character is read again, and what a kept result is
-- good for. The character is tests/character.lua's.
local T = _G.RTM_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue
local character = dofile("tests/character.lua")

test("context: the signature follows gear, level and talents, and nothing else", function()
    local ns, m, who = character("forever", {})
    local first = ns.Context.Signature()
    who.stats[4] = 500
    m.__fire("UNIT_STATS", "player")
    assertEqual(ns.Context.Signature(), first, "a buff does not empty the kept results")
    assertEqual(ns.Context.Get().attributes.intellect, 500)
    local seen = { [first] = true }
    local function moved(what, event)
        m.__fire(event)
        local now = ns.Context.Signature()
        assertTrue(not seen[now], what .. " did not change it")
        seen[now] = true
    end
    who.links[5] = "|Hitem:19682|h"
    moved("gear", "PLAYER_EQUIPMENT_CHANGED")
    who.level = 61
    moved("level", "PLAYER_LEVEL_UP")
    who.talents = { [11232] = 1 }
    moved("a talent", "TRAIT_CONFIG_UPDATED")
    who.talents = { [11232] = 2 }
    moved("its next rank", "TRAIT_CONFIG_UPDATED")
    who.dualWield = true
    moved("a weapon in the off hand", "PLAYER_LEVEL_UP")
end)

test("context: a trainer teaches you to dual wield, and other spells change nothing", function()
    local ns, m, who = character("forever", { class = "WARRIOR" })
    local first = ns.Context.Signature()
    m.__fire("SPELLS_CHANGED")
    assertEqual(ns.Context.Signature(), first)
    who.dualWield = true
    m.__fire("SPELLS_CHANGED")
    assertTrue(ns.Context.Signature() ~= first, "red under: only a change of gear, a level or a loading screen told")
    assertEqual(ns.Context.Get().dualWield, true)
end)

test("context: asking twice reads the client once", function()
    local reads = 0
    local ns = character("forever", { change = function(m)
        local real = m.UnitStat
        m.UnitStat = function(...) reads = reads + 1; return real(...) end
    end })
    ns.Context.Get()
    local after = reads
    ns.Context.Get()
    ns.Context.Signature()
    assertTrue(after > 0)
    assertEqual(reads, after)
end)

test("context: a character first read in a fight is read again after it, and old results with it", function()
    local ns, m, who = character("forever", { fighting = true, hide = T.secret, change = T.installSecretValue })
    assertEqual(ns.Context.Get().attributes.intellect, nil)
    assertEqual(ns.Context.Get().partial, true)
    local during = ns.Context.Signature()
    who.fighting, who.hide = false, function(value) return value end
    m.__fire("PLAYER_REGEN_ENABLED")
    assertTrue(ns.Context.Signature() ~= during, "the holes are filled, so what was kept is not good")
    assertEqual(ns.Context.Get().partial, nil)
    assertEqual(ns.Context.Get().attributes.intellect, 200)
end)

test("context: a value a fight changes without hiding it is left as it was", function()
    local ns, m, who = character("forever", {})
    local before = ns.Context.Get().healthPerSpirit
    who.fighting = true
    m.GetHealthRegenFromSpirit = function() return 0 end
    m.__fire("UNIT_STATS", "player")
    assertEqual(ns.Context.Get().healthPerSpirit, before)
end)

test("context: after a change of gear the numbers are provisional until they are read outside combat", function()
    local ns, m, who = character("forever", {})
    ns.Context.Get()
    who.fighting, who.links[16] = true, "staff"
    m.__fire("PLAYER_EQUIPMENT_CHANGED")
    who.stats[4] = 210
    m.__fire("UNIT_STATS", "player")
    local during = ns.Context.Signature()
    assertEqual(ns.Context.Get().attributes.intellect, 200)
    who.fighting = false
    m.__fire("PLAYER_REGEN_ENABLED")
    local after = ns.Context.Signature()
    assertTrue(after ~= during, "red under: results of the old numbers kept")
    assertEqual(ns.Context.Get().attributes.intellect, 210)
    m.__fire("UNIT_STATS", "player")
    assertEqual(ns.Context.Signature(), after, "and once is enough")
end)

test("context: another unit's stats do not settle a change of gear, and one the game hides does", function()
    local ns, m, who = character("forever", { change = T.installSecretValue })
    ns.Context.Signature()
    who.links[5] = "vest"
    m.__fire("PLAYER_EQUIPMENT_CHANGED")
    local gap = ns.Context.Signature()
    m.__fire("UNIT_STATS", "party1")
    assertEqual(ns.Context.Signature(), gap)
    m.__fire("UNIT_STATS", T.secret("player"))
    assertTrue(ns.Context.Signature() ~= gap)
end)

test("context: a change of numbers walks neither the talents nor the gear", function()
    local walks = 0
    local ns, m, who = character("forever", { talents = { [11232] = 1 }, change = function(m)
        local node, link = m.C_Traits.GetNodeInfo, m.GetInventoryItemLink
        m.C_Traits.GetNodeInfo = function(...) walks = walks + 1; return node(...) end
        m.GetInventoryItemLink = function(...) walks = walks + 1; return link(...) end
    end })
    ns.Context.Get()
    assertTrue(walks > 0)
    walks, who.stats[4] = 0, 300
    m.__fire("UNIT_STATS", "player")
    assertEqual(ns.Context.Get().attributes.intellect, 300)
    assertEqual(walks, 0)
end)

test("context: a character first read in a fight reads only numbers again while it lasts", function()
    local walks = 0
    local ns, m = character("forever", { fighting = true, hide = T.secret, change = function(m)
        T.installSecretValue(m)
        local link = m.GetInventoryItemLink
        m.GetInventoryItemLink = function(...) walks = walks + 1; return link(...) end
    end })
    local first = ns.Context.Signature()
    walks = 0
    m.__fire("UNIT_STATS", "player")
    assertEqual(ns.Context.Signature(), first)
    assertEqual(walks, 0)
end)

test("context: standing up again reads the character afresh", function()
    local ns, _, who = character("forever", {})
    local first = ns.Context.Signature()
    ns.SetByPath("enabled", false)
    who.links[1] = "|Hitem:1|h"
    ns.SetByPath("enabled", true)
    assertTrue(ns.Context.Signature() ~= first)
end)

test("context: what your own weights are kept under: class and tree, class and specialization, or class alone", function()
    local groups = {}
    local who = { change = function(m)
        m.C_Traits.GetGroupDisplayInfoByTreeID = function() return { { groupID = 1, orderIndex = 1 }, { groupID = 2, orderIndex = 2 } } end
        m.C_Traits.GetGroupCurrencyInfo = function() return groups end
    end }
    local ns, m = character("forever", who)
    assertEqual(ns.Context.Get().build, "MAGE")
    local before = ns.Context.Signature()
    groups = { { traitNodeGroupID = 1, currencyInfos = { { spent = 3 } } }, { traitNodeGroupID = 2, currencyInfos = { { spent = 8 } } } }
    m.__fire("TRAIT_CONFIG_UPDATED")
    assertEqual(ns.Context.Get().tree, 2)
    assertEqual(ns.Context.Get().build, "MAGE:2")
    assertTrue(ns.Context.Signature() ~= before)
    assertEqual((character("retail", { spec = 63 })).Context.Get().build, "MAGE:63")
end)

test("context: Retail keeps its specialization and reads no talent table", function()
    local ns = character("retail", { spec = 63, role = "DAMAGER", primary = 4, talents = { [11232] = 5 } })
    local ctx = ns.Context.Get()
    assertEqual(ctx.formulas, nil)
    assertEqual(ctx.spec, 63)
    assertEqual(ctx.primary, 4)
    assertEqual(ctx.talents.raises.intellect, nil)
    assertTrue(ns.Context.Signature():find("63", 1, true) ~= nil)
end)

test("context: a change of gear does not walk the talents again, and any other change does", function()
    local walks = 0
    local ns, m, who = character("forever", { talents = { [11232] = 5 }, change = function(m)
        local nodes = m.C_Traits.GetTreeNodes
        m.C_Traits.GetTreeNodes = function(...) walks = walks + 1 return nodes(...) end
    end })
    local Context = ns.Context
    local function settle() m.__fire("UNIT_STATS", "player") return Context.Get() end
    Context.Get()
    walks = 0
    who.links[5] = "another"
    m.__fire("PLAYER_EQUIPMENT_CHANGED", 5)
    Context.Get()
    assertEqual(settle().worn[5], "another")
    assertEqual(walks, 0)
    assertEqual(settle().talents.raises.intellect, 1.1)
    who.talents[11232] = 4
    m.__fire("PLAYER_TALENT_UPDATE")
    Context.Get()
    m.__fire("PLAYER_EQUIPMENT_CHANGED", 5)           -- on top of it, before the numbers came
    who.talents[11232] = 3
    -- red under: a first look taken for the last, while the game is still changing
    assertEqual(settle().talents.raises.intellect, 1.06)
    who.talents = {}
    m.__fire("PLAYER_TALENT_UPDATE")
    settle()
    walks = 0
    m.__fire("PLAYER_EQUIPMENT_CHANGED", 5)
    Context.Get()
    assertTrue(walks > 0, "no talents may be talents that had not loaded")
end)

test("context: another player's change of specialization changes nothing", function()
    local ns, m, who = character("forever", {})
    ns.Context.Get()
    local first = ns.Context.Signature()
    who.talents = { [11232] = 1 }
    m.__fire("PLAYER_SPECIALIZATION_CHANGED", "party2")
    -- red under: an OnCharacterChanged that does not ask whose change it was
    assertEqual(ns.Context.Signature(), first)
    m.__fire("PLAYER_SPECIALIZATION_CHANGED", "player")
    assertTrue(ns.Context.Signature() ~= first, "yours does")
end)

test("context: with the addon off, your build is read each time it is asked for", function()
    local ns, _, who = character("retail", { class = "MAGE", primary = 4, spec = 64 })
    assertEqual(ns.Context.Get().build, "MAGE:64")
    ns.SetByPath("enabled", false)
    who.spec = 63
    -- red under: a Get that waits for an event nobody hears while the addon is off
    assertEqual(ns.Context.Get().build, "MAGE:63")
    ns.SetByPath("enabled", true)
    assertEqual(ns.Context.Get().build, "MAGE:63")
end)
