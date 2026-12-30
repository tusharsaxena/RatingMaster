-- tests/test_answer.lua — modules/Answer.lua: one link through the whole pipeline, and when a kept answer is let go
-- (spec §9). The character is tests/character.lua's, Pawn is tests/fake_pawn.lua's.
local T = _G.RTM_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue
local character = dofile("tests/character.lua")
local fakePawn = dofile("tests/fake_pawn.lua")

-- An addon whose game has these items: { [link] = { stats, equipLoc, class, subclass } }. `asked` counts GetItemStats.
local function game(client, who, stock)
    local asked = {}
    local change = who.change
    who.change = function(m)
        m.C_Item.GetItemInfo = function(link)
            local have = stock[link]
            if not have or have.unloaded then return nil end
            return link, link, 3, 60, 60, "", "", 1, have[2] or "INVTYPE_CHEST", 1, 1, have[3] or 4, have[4] or 1, 1, 0, nil
        end
        m.C_Item.GetItemStats = function(link)
            asked[link] = (asked[link] or 0) + 1
            return stock[link] and stock[link][1]
        end
        if change then change(m) end
    end
    local ns, m = character(client, who)
    return ns.Answer, asked, ns, m, who
end

local INT, STA = "ITEM_MOD_INTELLECT_SHORT", "ITEM_MOD_STAMINA_SHORT"
local function vests()
    return { new = { { [INT] = 13 } }, old = { { [INT] = 10 } }, other = { { [INT] = 20 } }, bag = { {}, "INVTYPE_BAG", 1, 0 } }
end

test("answer: a link comes back read, converted and compared", function()
    local Answer = game("forever", { links = { [5] = "old" } }, vests())
    local got = Answer.For("new")
    assertEqual(got.item.stats.intellect, 13)
    assertEqual(got.comparison.mode, "single")
    assertEqual(got.comparison.columns[1].rows.mana.change, 45)
    assertTrue(got.result == got.comparison.columns[1].result, "the lines and the block say the same")
    assertEqual(Answer.For("old").comparison.mode, "worn")
    assertEqual(Answer.For("bag"), nil)
    assertEqual(Answer.For(nil), nil)
end)

test("answer_cached_until_signature: a repeat is the same table, until your gear changes", function()
    local Answer, asked, _, m, who = game("forever", { links = { [5] = "old" } }, vests())
    local first = Answer.For("new")
    m.__fire("UNIT_STATS", "player")
    assertTrue(Answer.For("new") == first, "a buff keeps it")
    assertEqual(asked.new, 1)
    assertEqual(asked.old, 1)
    Answer.For("other")
    assertEqual(asked.old, 1, "what you wear is read once, not once per item")
    who.links[5] = "other"
    m.__fire("PLAYER_EQUIPMENT_CHANGED")
    local second = Answer.For("new")
    assertTrue(second ~= first)
    assertTrue(second.comparison.columns[1].rows.mana.change < 0)
end)

test("answer: gear changed in a fight is worked out again after it, from the right totals", function()
    local stock = vests()
    stock.old[1][INT], stock.new[1][INT] = 10, 15
    local Answer, _, _, m, who = game("forever", { stats = { 40, 50, 100, 25, 120 }, links = {} }, stock)
    assertTrue(Answer.For("new") ~= nil)
    who.fighting, who.links[5], who.stats[4] = true, "old", 35
    m.__fire("PLAYER_EQUIPMENT_CHANGED")
    m.__fire("UNIT_STATS", "player")
    Answer.For("new")
    who.fighting = false
    m.__fire("PLAYER_REGEN_ENABLED")
    -- Without the old vest you have 25, so all 15 are past the first 20.
    assertEqual(Answer.For("new").result.mana.value, 225, "red under: 155, from 25 less the vest's 10")
end)

test("answer: an item seen between a change of gear and the game's new totals is worked out again", function()
    local Answer, _, _, m, who = game("forever", { stats = { 40, 50, 100, 35, 120 }, links = { [5] = "other" } }, vests())
    Answer.For("new")
    who.links[5] = nil
    m.__fire("PLAYER_EQUIPMENT_CHANGED")
    Answer.For("new")
    who.stats[4] = 15
    m.__fire("UNIT_STATS", "player")
    assertEqual(Answer.For("new").result.mana.value, 5 + 8 * 15, "13 Intellect on top of 15")
end)

test("answer: a repeat hover makes no garbage", function()
    local Answer = game("forever", { links = { [5] = "old" } }, vests())
    Answer.For("new"); Answer.For("bag")
    collectgarbage("collect"); collectgarbage("stop")
    local before = collectgarbage("count")
    for _ = 1, 1000 do Answer.For("new"); Answer.For("bag") end
    local after = collectgarbage("count")
    collectgarbage("restart")
    assertTrue(after - before < 6, ("%.1f KB in 2000 hovers"):format(after - before))      -- as in test_item_tip.lua
end)

test("answer: your weights and the figure's source take effect at once", function()
    local Answer, _, ns = game("forever", { links = { [5] = "old" } }, vests())
    assertEqual(Answer.For("new").comparison.columns[1].upgrade, nil)
    local upgrade = ns.db.profile.upgrade
    upgrade.weights = { [ns.Context.Get().build] = { intellect = 1 } }
    local badge = Answer.For("new").comparison.columns[1].upgrade
    assertEqual(badge.kind, "up")
    assertTrue(math.abs(badge.percent - 30) < 0.001)
    upgrade.source = "off"
    assertEqual(Answer.For("new").comparison.columns[1].upgrade, nil)
end)

test("answer: an item or a worn item that is still loading is pending, and never kept", function()
    local stock = vests()
    stock.new.unloaded = true
    local Answer = game("forever", { links = { [5] = "old" } }, stock)
    assertEqual(select(2, Answer.For("new")), "pending")
    stock.new.unloaded, stock.old.unloaded = nil, true
    assertEqual(select(2, Answer.For("new")), "pending", "red under: the slot taken for empty")
    stock.old.unloaded = nil
    assertEqual(Answer.For("new").comparison.mode, "single")
end)

test("answer: something hidden answers secret, whichever item hides it, and is asked again", function()
    local hidden = "old"
    local who = { links = { [5] = "old" }, change = function(m)
        T.installSecretValue(m)
        local real = m.C_Item.GetItemInfo
        m.C_Item.GetItemInfo = function(link)
            if link == hidden then return T.secret(link) end
            return real(link)
        end
    end }
    local Answer = game("forever", who, vests())
    assertEqual(select(2, Answer.For("new")), "secret")
    hidden = "other"
    assertEqual(select(2, Answer.For("other")), "secret")
    assertEqual(select(2, Answer.For(T.secret("new"))), "secret")
    hidden = nil
    assertTrue(Answer.For("other") ~= nil)
end)

test("answer: an item your class can never use has results and no comparison", function()
    local Answer = game("forever", { links = {} }, { plate = { { [STA] = 10 }, "INVTYPE_CHEST", 4, 4 } })
    local got = Answer.For("plate")
    assertEqual(got.comparison, nil)
    assertEqual(got.result.health.value, 100)
end)

test("answer: a figure Pawn still owes comes at a later hover, and is not asked for without end", function()
    local pawn = { loading = true, values = { new = { S = { 12, 12 } }, old = { S = { 10, 10 } } }, starter = { [2] = "S" }, scales = {} }
    local who = { spec = 63, links = { [5] = "old" }, change = function(m) fakePawn(m, pawn) end }
    local Answer = game("retail", who, vests())
    local got = Answer.For("new")
    assertEqual(got.comparison.columns[1].upgrade, nil)
    assertEqual(got.comparison.columns[1].rows.intellect.change, 3, "the rest does not wait")
    pawn.loading = false
    assertEqual(math.floor(Answer.For("new").comparison.columns[1].upgrade.percent + 0.5), 20)
    pawn.values = {}
    for _ = 1, 40 do Answer.For("other") end
    local asked = pawn.asked
    Answer.For("other")
    assertEqual(pawn.asked, asked)
end)

test("answer: with Pawn, a worn trinket without stats is the one to replace", function()
    local pawn = { values = { new = { S = { 13, 13 } }, good = { S = { 10, 10 } } }, starter = { [2] = "S" }, scales = {} }
    local who = { spec = 63, links = { [13] = "good", [14] = "blank" }, change = function(m) fakePawn(m, pawn) end }
    local function trinket(stats) return { stats, "INVTYPE_TRINKET", 4, 0 } end
    local Answer = game("retail", who, { new = trinket({ [INT] = 13 }), good = trinket({ [INT] = 10 }), blank = trinket({}) })
    local got = Answer.For("new").comparison
    assertEqual(got.columns[1].upgrade.kind, "up")
    assertEqual(got.columns[2].upgrade and got.columns[2].upgrade.kind, "up", "red under: no figure, no best swap and no badge")
    assertEqual(got.best, 2)
end)

test("answer: closing Pawn's window lets go of figures its scales may have changed", function()
    local pawn = { values = { new = { S = { 12, 12 } }, old = { S = { 10, 10 } } }, starter = { [2] = "S" }, scales = {} }
    local who = { spec = 63, links = { [5] = "old" }, change = function(m) fakePawn(m, pawn) end }
    local Answer = game("retail", who, vests())
    Answer.For("new")
    pawn.values.new.S = { 15, 15 }
    pawn.close()
    assertEqual(math.floor(Answer.For("new").comparison.columns[1].upgrade.percent + 0.5), 50)
end)

test("answer: turned off, it holds on to nothing; and it never grows without end", function()
    local Answer, asked, ns = game("forever", { links = { [5] = "old" } }, setmetatable(vests(), { __index = function() return { { [INT] = 1 } } end }))
    Answer.For("new")
    ns.SetByPath("enabled", false)
    ns.SetByPath("enabled", true)
    Answer.For("new")
    assertEqual(asked.new, 2)
    for i = 1, 600 do Answer.For("item" .. i) end
    Answer.For("new")
    assertEqual(asked.new, 3)
end)

-- ── A second copy of what you wear ────────────────────────────────────────────────────────────

-- The guid of what is worn in each slot, by the client's own call.
local function named(m, guids)
    m.ItemLocation = { CreateFromEquipmentSlot = function(_, slot) return { slot = slot } end }
    m.C_Item.GetItemGUID = function(place) return guids[place.slot] end
end

test("answer_second_copy: another copy of what you wear is compared, and the one you wear is not", function()
    for _, client in ipairs({ "forever", "retail" }) do
        local guids = { [5] = "Item-1" }
        local who = { links = { [5] = "old" }, change = function(m) named(m, guids) end }
        local Answer = game(client, who, vests())
        assertEqual(Answer.For("old", "Item-1").comparison.mode, "worn")
        local copy = Answer.For("old", "Item-2")
        assertEqual(copy.comparison.mode, "single")          -- red under: "You are wearing this" on the one in your bag
        for key, row in pairs(copy.comparison.columns[1].rows) do assertEqual(row.change, 0, key) end
        assertTrue(Answer.For("old", "Item-2") == copy, "kept")
        assertEqual(Answer.For("old", "Item-1").comparison.mode, "worn", "and not in the other's place")
        assertEqual(Answer.For("old").comparison.mode, "worn", "a link in chat says nothing about whose it is")
        -- You put the copy on: no link changes.
        guids[5] = "Item-2"
        assertEqual(Answer.For("old", "Item-2").comparison.mode, "worn", "red under: the kept answer believed")
        assertEqual(Answer.For("old", "Item-1").comparison.mode, "single")
        guids[5] = nil
        assertEqual(Answer.For("old", "Item-1").comparison.mode, "worn", "the game does not say which one you wear")
    end
end)

test("answer_second_copy: a full store never puts a copy's answer in the worn one's place", function()
    local stock = { old = { { [INT] = 10 } } }
    for i = 1, 499 do stock["item" .. i] = { { [INT] = i } } end
    local Answer = game("forever", { links = { [5] = "old" }, change = function(m) named(m, { [5] = "Item-1" }) end }, stock)
    for i = 1, 499 do Answer.For("item" .. i) end
    assertEqual(Answer.For("old", "Item-2").comparison.mode, "single")
    assertEqual(Answer.For("old", "Item-1").comparison.mode, "worn")
    assertEqual(Answer.For("old").comparison.mode, "worn")
end)

test("answer_second_copy: a ring goes against both of yours, a unique one against its twin", function()
    local stock = { band = { { [INT] = 9 }, "INVTYPE_FINGER" }, other = { { [INT] = 4 }, "INVTYPE_FINGER" } }
    local unique = false
    local who = { links = { [11] = "band", [12] = "other" }, change = function(m)
        named(m, { [11] = "Item-1", [12] = "Item-9" })
        m.C_Item.GetItemInfoInstant = function(link) return link == "band" and 1 or 2 end
        m.C_Item.GetItemUniquenessByID = function(id) return unique and (id == 1 or id == "band") end
    end }
    local Answer = game("forever", who, stock)
    local got = Answer.For("band", "Item-2").comparison
    assertEqual(got.mode, "pair")
    assertEqual(got.columns[1].rows.mana.change, 0)
    assertEqual(got.columns[2].rows.mana.change, 75)
    assertEqual(Answer.For("band", "Item-1").comparison.mode, "worn")
    unique = true
    Answer.Drop()
    got = Answer.For("band", "Item-2").comparison
    assertEqual(got.mode, "single", "a second one cannot be worn beside the first")
    assertEqual(got.columns[1].slot, 11)
    assertEqual(got.columns[1].rows.mana.change, 0)
end)

test("answer_second_copy: the item tooltip's data stands in where the client has no such call", function()
    local who = { links = { [5] = "old" }, change = function(m)
        m.C_Item.GetItemGUID, m.ItemLocation = nil, nil
        m.C_TooltipInfo = m.C_TooltipInfo or {}
        m.C_TooltipInfo.GetInventoryItem = function(_, slot) return slot == 5 and { guid = "Item-1" } or nil end
    end }
    local Answer = game("forever", who, vests())
    assertEqual(Answer.For("old", "Item-1").comparison.mode, "worn")
    assertEqual(Answer.For("old", "Item-2").comparison.mode, "single")
end)

test("answer: Pawn's window closing while the addon is off drops nothing", function()
    local close
    local ns = character("retail", { spec = 63, links = {}, change = function(m)
        fakePawn(m, { values = {}, starter = { [2] = "S" }, scales = {} })
        m.PawnUIFrame = { HookScript = function(_, script, fn) if script == "OnHide" then close = fn end end }
    end })
    ns.Answer.For("|Hitem:1|h")
    local drops, drop = 0, ns.Answer.Drop
    ns.Answer.Drop = function() drops = drops + 1 return drop() end
    assertTrue(close ~= nil, "the hook is on")
    close()
    assertEqual(drops, 1)
    ns.SetByPath("enabled", false)
    drops = 0
    close()
    -- red under: a hook that does not ask whether the addon stands down (slash-commands-§7)
    assertEqual(drops, 0)
end)

test("answer: an item whose effect had no words is read anew after a while", function()
    local ns, m = character("forever", { links = {} })
    local reads = 0
    ns.Reader.Read = function(link)
        reads = reads + 1
        return { link = link, equipLoc = "INVTYPE_CHEST", classID = 4, subClassID = 1, stats = {}, uncounted = {}, lines = {},
                 wordless = reads == 1 or nil }
    end
    m.__now = 100
    ns.Answer.For("|Hitem:1|h")
    ns.Answer.For("|Hitem:1|h")
    assertEqual(reads, 1)
    m.__now = 131
    ns.Answer.For("|Hitem:1|h")
    -- red under: a given-up item kept until your gear changes, though its words came since
    assertEqual(reads, 2)
    m.__now = 200
    ns.Answer.For("|Hitem:1|h")
    assertEqual(reads, 2, "and then it is kept like any other")
end)
