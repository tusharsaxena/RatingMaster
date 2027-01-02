-- tests/test_item_tip.lua — the block in the item tooltip, end to end: modules/ItemTip.lua, TipBlock.lua, TipView.lua and
-- TipText.lua on the tooltip double (tests/mock_tooltip.lua). What it looks like in the game is for the smoke tests.
local T = _G.RTM_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue
local character = dofile("tests/character.lua")
local Tip = dofile("tests/mock_tooltip.lua")

local INT, STA, SHIT, SCRIT = "ITEM_MOD_INTELLECT_SHORT", "ITEM_MOD_STAMINA_SHORT", "ITEM_MOD_HIT_SPELL_RATING_SHORT",
    "ITEM_MOD_CRIT_SPELL_RATING_SHORT"

local function stockOf()
    return {
        new = { { [INT] = 13, [STA] = 5, [SHIT] = 16 } }, old = { { [INT] = 10, [STA] = 5, [SCRIT] = 14 } },
        ring = { { [INT] = 10 }, "INVTYPE_FINGER" }, ringA = { { [INT] = 4 }, "INVTYPE_FINGER" },
        ringB = { { [STA] = 9 }, "INVTYPE_FINGER" },
        staff = { { [INT] = 30 }, "INVTYPE_2HWEAPON", 2, 10 }, blade = { { [INT] = 5 }, "INVTYPE_WEAPONMAINHAND", 2, 15 },
        orb = { { [INT] = 6 }, "INVTYPE_HOLDABLE", 4, 0 }, bag = { {}, "INVTYPE_BAG", 1, 0 },
    }
end

-- A game with these items and a tooltip: { ns, m, tips, tip, stock, who }.
local function open(who, client)
    who = who or { links = { [5] = "old" } }
    local g = { stock = stockOf(), who = who, asked = 0, keys = {} }
    who.change = function(m)
        g.tips = Tip.install(m)
        m.C_Item.GetItemInfo = function(link)
            local have = g.stock[link]
            if not have or have.unloaded then return nil end
            return have.name or link, link, have.quality or 3, 60, 60, "", "", 1, have[2] or "INVTYPE_CHEST", 1, 1, have[3] or 4, have[4] or 1, 1, 0, nil
        end
        m.C_Item.GetItemStats = function(link)
            g.asked = g.asked + 1
            if g.onStats then g.onStats() end
            return g.stock[link] and g.stock[link][1]
        end
        m.ITEM_QUALITY_COLORS = { [2] = { r = 0, g = 1, b = 0 }, [3] = { r = 0, g = 0, b = 1 } }
        m.IsShiftKeyDown = function() return g.keys.shift == true end
        m.IsControlKeyDown = function() return g.keys.ctrl == true end
        m.IsAltKeyDown = function() return g.keys.alt == true end
    end
    g.ns, g.m = character(client or "forever", who)
    g.tip = g.tips.tooltip("GameTooltip")
    g.cfg = g.ns.db.profile.summary
    return g
end

local function bare(text) return (text:gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

-- What hangs on line `at`, added to `out`: the middle column's text, the label's, the bar's length.
local function hungAt(g, tip, at, out)
    for _, r in ipairs(g.tips.hung(tip)) do
        local here = r.to.line == at
        if here and r.kind == "string" then
            if r.point == "LEFT" then out.label = r.text elseif r.x ~= 0 then out.mid = r.text end
        elseif here and r.h == 9 then
            out.bar = (r.point == "LEFT" and 1 or -1) * r.w
        end
    end
    return out
end

-- The line whose left side is `left`: { left, right, mid, bar, label, at }, or nil.
local function row(g, left, tip)
    tip = tip or g.tip
    for at, line in ipairs(tip.lines) do
        if bare(line.left) == left then
            return hungAt(g, tip, at, { left = left, right = line.right and bare(line.right), color = line.rightColor, at = at })
        end
    end
end

local function all(g, tip)
    local out = {}
    for i, text in ipairs(g.tips.texts(tip or g.tip)) do out[i] = bare(text) end
    return table.concat(out, "\n")
end
local function has(g, text, tip) return all(g, tip):find(text, 1, true) ~= nil end

-- ── The table ─────────────────────────────────────────────────────────────────────────────────

test("tip_table_rows: each stat has its total and its change, in your list's order", function()
    local g = open()
    g.tips.show(g.tip, "new")
    assertTrue(has(g, "Rating Master"), all(g))
    assertTrue(has(g, "vs. Equipped  old"), all(g))
    assertEqual(row(g, "Stat").mid, "This item")
    assertEqual(row(g, "Stat").right, "Change")
    local mana, hit, crit = row(g, "Mana"), row(g, "Spell hit"), row(g, "Spell crit")
    assertEqual(mana.mid, "195")
    assertEqual(mana.right, "+45")
    assertEqual(hit.mid, "1.60%")
    assertEqual(hit.right, "+1.60%")
    assertTrue(crit.right:find("^%-") ~= nil, crit.right)
    assertTrue(mana.at < hit.at and hit.at < crit.at, all(g))
    assertEqual(row(g, "Health").right, "0", "no change is a plain zero")
    assertTrue(mana.color[2] > mana.color[1] and crit.color[1] > crit.color[2], "green for more, red for less")
    assertTrue(not has(g, "Attack power"), "a mage is not told")
end)

test("tip: the figures shown, the heading, the badge and unchanged stats follow the settings", function()
    local g = open()
    g.cfg.show = "change"
    g.tips.show(g.tip, "new")
    assertEqual(row(g, "Mana").mid, nil)
    assertEqual(row(g, "Mana").right, "+45")
    g.cfg.show = "total"
    g.tips.show(g.tip, "new")
    assertEqual(row(g, "Mana").right, "195")
    g.cfg.hideUnchanged, g.cfg.heading, g.cfg.decimals = true, false, 1
    g.cfg.show = "both"
    g.tips.show(g.tip, "new")
    assertEqual(row(g, "Health"), nil)
    assertTrue(not has(g, "Rating Master"), all(g))
    assertEqual(row(g, "Spell hit").right, "+1.6%")
end)

test("tip: the badge says the figure, and stays when the heading is off", function()
    local g = open()
    g.ns.db.profile.upgrade.weights = { [g.ns.Context.Get().build] = { intellect = 1 } }
    local function badge()
        for _, r in ipairs(g.tips.hung(g.tip)) do if r.kind == "frame" then return r end end
    end
    g.tips.show(g.tip, "new")
    assertEqual(badge().words.text, "Upgrade 30.0%")
    assertEqual(badge().to.line, row(g, "Rating Master").at)
    g.cfg.heading = false
    g.tips.show(g.tip, "new")
    assertEqual(badge().to.line, row(g, "vs. Equipped  old").at)
    g.cfg.badge = false
    g.tips.show(g.tip, "new")
    assertEqual(badge(), nil, "red under: the last item's figure on a line of this one for a frame")
    g.cfg.badge = true
    g.tips.show(g.tip, "new")
    assertEqual(badge().words.text, "Upgrade 30.0%", "and it comes back")
end)

test("tip_badge_room: with the heading off, the first row keeps the badge's room free at its right", function()
    local g = open()
    g.ns.db.profile.upgrade.weights = { [g.ns.Context.Get().build] = { intellect = 1 } }
    g.tips.show(g.tip, "new")
    local room = g.tip.lines[row(g, "Rating Master").at].right
    assertTrue(type(room) == "string" and room ~= "", "precondition: the heading keeps it")
    g.ns.SetByPath("summary.heading", false)
    g.tips.show(g.tip, "new")
    -- red under: a Build that gives the first row no badgeRoom, so the badge lies over the item's name
    assertEqual(g.tip.lines[row(g, "vs. Equipped  old").at].right, room)
    g.ns.SetByPath("summary.badge", false)
    g.tips.show(g.tip, "new")
    assertEqual(g.tip.lines[row(g, "vs. Equipped  old").at].right, nil, "no badge, no room")
end)

test("tip_badge_fits: the badge is Search Master's size, and its color ends where its words do", function()
    local g = open()
    g.ns.db.profile.upgrade.weights = { [g.ns.Context.Get().build] = { intellect = 1 } }
    g.tips.show(g.tip, "new")
    local badge
    for _, r in ipairs(g.tips.hung(g.tip)) do if r.kind == "frame" then badge = r end end
    assertEqual(badge.h, 14)
    assertEqual(badge.words.font.size, 10)
    assertEqual(badge.words.w, nil, "red under: a width reckoned from the letters, wider than the words")
    local left, right = 0, 0
    for _, part in ipairs(badge.parts) do
        if part.to == badge.words then
            if part.relPoint == "LEFT" then left = left + 1 assertEqual(part.x, -5) end
            if part.relPoint == "RIGHT" then right = right + 1 assertEqual(part.x, 5) end
            assertEqual(part.w, 4)
        end
    end
    assertEqual(left, 2)
    assertEqual(right, 2)
end)

test("tip: an empty slot, an item you wear and an item of no use", function()
    local g = open()
    g.who.links[5] = nil
    g.m.__fire("PLAYER_EQUIPMENT_CHANGED")
    g.tips.show(g.tip, "new")
    assertTrue(has(g, "vs. Equipped  Empty slot"), all(g))
    assertEqual(row(g, "Mana").right, "+195")
    g.who.links[5] = "old"
    g.m.__fire("PLAYER_EQUIPMENT_CHANGED")
    g.tips.show(g.tip, "old")
    assertEqual(#g.tip.lines, 1, "nothing on an item you wear")
    g.cfg.worn = true
    g.tips.show(g.tip, "old")
    assertTrue(has(g, "You are wearing this"), all(g))
    assertEqual(row(g, "Mana").right, "150")
    g.tips.show(g.tip, "bag")
    assertEqual(#g.tip.lines, 1)
end)

-- ── The other layouts ─────────────────────────────────────────────────────────────────────────

test("tip_bars_scaled_per_stat: a bar is a share of its own stat, left for less and right for more", function()
    local g = open()
    g.cfg.layout = "bars"
    g.tips.show(g.tip, "new")
    assertEqual(row(g, "Spell hit").bar, 60, "a stat won whole fills its half")
    assertEqual(row(g, "Mana").bar, math.floor(45 / 195 * 60 + 0.5), "45 of 195, however many more points than 1.6%")
    assertTrue(row(g, "Spell crit").bar < 0)
    assertEqual(row(g, "Health").bar, nil, "no change, no bar")
    assertEqual(row(g, "Mana").right, "+45")
    assertEqual(row(g, "Stat"), nil)
end)

test("tip: a layout with fewer parts leaves none of the last one's on show", function()
    local g = open()
    g.tips.show(g.tip, "new")
    g.cfg.layout = "bars"
    g.tips.show(g.tip, "new")
    for _, r in ipairs(g.tips.hung(g.tip)) do
        assertTrue(r.kind ~= "string", "left over: " .. tostring(r.text))
    end
end)

test("tip_gain_lose: what you gain and what you lose are sentences", function()
    local g = open()
    g.cfg.layout = "gain"
    g.tips.show(g.tip, "new")
    local gain, lose
    for _, r in ipairs(g.tips.hung(g.tip)) do
        if r.text == "Gain" then gain = r.to.line elseif r.text == "Lose" then lose = r.to.line end
    end
    assertTrue(gain and lose and gain < lose, all(g))
    assertTrue(has(g, "+45 mana"), all(g))
    assertTrue(has(g, "+1.60% spell hit"), all(g))
    assertTrue(bare(g.tip.lines[lose].left):find("spell crit", 1, true) ~= nil, all(g))
    assertTrue(not has(g, "health"), "a stat that stays is not in it")
    g.stock.same = { g.stock.old[1] }
    g.tips.show(g.tip, "same")
    assertTrue(has(g, "No change in the stats you show"), all(g))
end)

test("tip_gain_lose_one_side: a list of gains alone, or of losses alone, does not end in No change", function()
    local g = open()
    g.ns.SetByPath("summary.layout", "gain")
    g.stock.more, g.stock.less = { { [INT] = 13, [STA] = 5, [SCRIT] = 14 } }, { { [INT] = 7, [STA] = 5, [SCRIT] = 14 } }
    for link, amount in pairs({ more = "+45 mana", less = "-45 mana" }) do
        g.tips.show(g.tip, link)
        assertTrue(has(g, amount), all(g))
        local words = {}
        for _, r in ipairs(g.tips.hung(g.tip)) do if r.text == "Gain" or r.text == "Lose" then words[#words + 1] = r.text end end
        assertEqual(table.concat(words, " "), link == "more" and "Gain" or "Lose")
        -- red under: a LAYOUT.gain that asks for gains[1] alone, or for losses[1] alone, before it says No change
        assertTrue(not has(g, "No change"), all(g))
    end
end)

test("tip: with unchanged stats hidden, a copy of what you wear has no change, not no stats", function()
    for _, layout in ipairs({ "table", "bars", "gain" }) do
        local g = open()
        g.cfg.layout, g.cfg.hideUnchanged = layout, true
        g.stock.same = { g.stock.old[1] }
        g.tips.show(g.tip, "same")
        assertTrue(has(g, "No change in the stats you show"), all(g))
        assertTrue(not has(g, "None of the stats you show is on these items"), all(g))
        local ctx, only = g.ns.Context.Get(), {}
        for i, entry in ipairs(g.ns.StatLists.For(ctx)) do
            only[i] = { key = entry.key, when = entry.key == "dodge" and "always" or "never" }
        end
        g.ns.db.profile.stats.lists = { [ctx.build] = only }
        g.tips.show(g.tip, "same")
        assertTrue(has(g, "None of the stats you show is on these items"), all(g))
    end
end)

test("tip_two_columns_any_layout: two rings are always one table of two changes", function()
    for _, layout in ipairs({ "table", "bars", "gain" }) do
        local g = open({ links = { [11] = "ringA", [12] = "ringB" } })
        g.cfg.layout = layout
        g.tips.show(g.tip, "ring")
        local head = row(g, "Change against")
        assertEqual(head.mid, "Ring 1")
        assertEqual(head.right, "Ring 2")
        assertEqual(row(g, "Mana").mid, "+90")
        assertEqual(row(g, "Mana").right, "+150")
        assertTrue(has(g, "vs. Equipped  ringA, ringB"), all(g))
    end
end)

test("tip: with a figure for each, the better swap is named", function()
    local g = open({ links = { [11] = "ringA", [12] = "ringB" } })
    g.ns.db.profile.upgrade.weights = { [g.ns.Context.Get().build] = { intellect = 1, stamina = 0.1 } }
    g.tips.show(g.tip, "ring")
    assertTrue(has(g, "Best swap  ringB"), all(g))
    -- red under: two rings of one name, and nothing says which
    g.stock.ringA.name, g.stock.ringB.name = "Band", "Band"
    g.ns.Answer.Drop()
    g.tips.show(g.tip, "ring")
    assertTrue(has(g, "Best swap  Band (Ring 2)"), all(g))
end)

test("tip_badge_same_figure: two places with one figure share a badge", function()
    local g = open({ links = { [11] = "ringA", [12] = "ringB" } })
    g.ns.db.profile.upgrade.weights = { [g.ns.Context.Get().build] = { intellect = 1 } }
    local function badge()
        for _, r in ipairs(g.tips.hung(g.tip)) do if r.kind == "frame" then return r.words.text end end
    end
    g.stock.ringB[1] = { [INT] = 4 }
    g.tips.show(g.tip, "ring")
    assertTrue(has(g, "vs. Equipped  ringA, ringB"), "precondition: neither is the better one to swap\n" .. all(g))
    -- red under: a figureOf that answers nil for two columns when neither is the best
    assertEqual(badge(), "Upgrade 150%")
end)

test("tip: a two-hander is against both hands", function()
    local g = open({ links = { [16] = "blade", [17] = "orb" }, weapons = { staff = 10, blade = 15 } })
    g.tips.show(g.tip, "staff")
    assertTrue(has(g, "vs. Equipped  blade, orb"), all(g))
end)

-- ── What it is compared with ──────────────────────────────────────────────────────────────────

test("tip_vs_equipped: the worn item's name is in its quality's color, after words in the values' own", function()
    local g = open()
    g.stock.old.name, g.stock.old.quality = "Albinofur Vest", 2
    g.tips.show(g.tip, "new")
    local line = g.tip.lines[row(g, "vs. Equipped  Albinofur Vest").at]
    assertEqual(line.left, "vs. Equipped  |cff00ff00Albinofur Vest|r")
    local r, gr, b = g.ns.SkinColor("gtip.value")
    assertEqual(table.concat(line.color, " ", 1, 3), table.concat({ r, gr, b }, " "))
end)

test("tip_vs_name_missing: a name or a quality the client has not got is words that are true, or a plain name", function()
    local g = open()
    g.stock.old.name = ""
    g.tips.show(g.tip, "new")
    assertTrue(has(g, "vs. Equipped  the item you wear"), all(g))
    g.stock.old.name, g.stock.old.quality = "Vest", 99
    g.ns.Answer.Drop()
    g.tips.show(g.tip, "new")
    assertEqual(g.tip.lines[row(g, "vs. Equipped  Vest").at].left, "vs. Equipped  Vest")
    local two = open({ links = { [11] = "ringA", [12] = "ringB" } })
    two.stock.ringA.name = ""
    two.tips.show(two.tip, "ring")
    assertTrue(has(two, "vs. Equipped  Ring 1, ringB"), all(two))
    local staff = open({ links = { [16] = "blade", [17] = "orb" }, weapons = { staff = 10, blade = 15 } })
    staff.stock.orb.name = ""
    staff.tips.show(staff.tip, "staff")
    assertTrue(has(staff, "vs. Equipped  blade, Off hand"), all(staff))
end)

test("tip_vs_long_names: names that do not fit go on rows of their own, clear of the badge", function()
    local long = "Primal Champion's Battered Aegis of the Ancients"
    local g = open({ links = { [16] = "blade", [17] = "orb" }, weapons = { staff = 10, blade = 15 } })
    g.stock.blade.name, g.stock.orb.name = "Thunderfury, Blessed Blade", "Tome of Fiery Arcana"
    g.tips.show(g.tip, "staff")
    assertTrue(has(g, "vs. Equipped  Thunderfury, Blessed Blade\n    Tome of Fiery Arcana\n"), all(g))
    local h = open()
    h.stock.old.name = long
    h.tips.show(h.tip, "new")
    assertEqual(row(h, "    " .. long).at, row(h, "vs. Equipped").at + 1)
    assertEqual(h.tip.lines[row(h, "    " .. long).at].wrap, true, "red under: a tooltip as wide as the name")
    -- With the heading off the badge stands on this row, which has less room.
    h.stock.old.name = "Vest of the Eighth Watch"
    h.ns.db.profile.upgrade.weights = { [h.ns.Context.Get().build] = { intellect = 1 } }
    h.tips.show(h.tip, "new")
    assertTrue(has(h, "vs. Equipped  Vest of the Eighth Watch"), all(h))
    h.cfg.heading = false
    h.tips.show(h.tip, "new")
    assertEqual(row(h, "    Vest of the Eighth Watch").at, row(h, "vs. Equipped").at + 1)
end)

-- ── Full detail ───────────────────────────────────────────────────────────────────────────────

test("tip_shift_adds: the key brings the rest of your list, under the same heads and with no line under a stat", function()
    local g = open({ links = { [5] = "old" }, talents = {} })
    g.tips.show(g.tip, "new")
    assertEqual(row(g, "Intellect"), nil)
    g.keys.shift = true
    g.tips.show(g.tip, "new")
    assertTrue(has(g, "vs. Equipped  old") and not has(g, "full detail"), all(g))
    assertEqual(row(g, "Intellect").right, "+3")
    -- red under: columns that lose their names while the key is held
    assertEqual(row(g, "Stat").mid, "This item")
    assertEqual(row(g, "Stat").right, "Change")
    assertTrue(not has(g, "\n    "), "a line under a stat: " .. all(g))
    g.cfg.detail = "ctrl"
    g.tips.show(g.tip, "new")
    assertEqual(row(g, "Intellect"), nil, "another key now")
    g.keys.shift, g.cfg.detail = false, "always"
    g.tips.show(g.tip, "new")
    assertEqual(row(g, "Intellect").right, "+3")
    assertTrue(row(g, "Stat") ~= nil)
    for _, layout in ipairs({ "bars", "gain" }) do
        g.cfg.layout = layout
        g.tips.show(g.tip, "new")
        assertTrue(not has(g, "\n    ") and not has(g, "13 Intellect"), all(g))
    end
end)

test("tip: what is not counted is listed in full detail, and can be switched off", function()
    local g = open()
    local real = g.ns.Answer.For
    g.ns.Answer.For = function(link)
        local answer = real(link)
        if answer then
            answer.item.uncounted = { { kind = "use", text = "Use: Heals you for 100." }, { kind = "set", text = "Set: a" },
                                      { kind = "set", text = "Set: b" } }
            answer.item.set = { id = 1, name = "Vestments", worn = 1, total = 3 }
            answer.comparison.columns[1].broken = { { text = "Set: +10 armor", sure = true } }
        end
        return answer
    end
    g.tips.show(g.tip, "new")
    assertTrue(not has(g, "Not counted"), all(g))
    g.keys.shift = true
    g.tips.show(g.tip, "new")
    assertTrue(has(g, "Not counted"), all(g))
    assertTrue(has(g, "Use: Heals you for 100."), all(g))
    assertTrue(has(g, "You would lose: Set: +10 armor"), all(g))
    assertEqual(select(2, all(g):gsub("Set bonus: you wear 1 of 3 pieces", "")), 1)
    g.cfg.uncounted = false
    g.tips.show(g.tip, "new")
    assertTrue(not has(g, "Not counted"), all(g))
end)

test("tip_estimate_footnote_only_when_shown: the mark and its footnote come together", function()
    local g = open()
    local rows = g.ns.Answer.For("new").comparison.columns[1].rows
    for _, one in pairs(rows) do one.estimate = nil end
    g.tips.show(g.tip, "new")
    assertTrue(not has(g, "~"), all(g))
    rows.armor = { total = 5, change = 5, estimate = true }
    g.keys.alt, g.cfg.detail = false, "alt"
    g.tips.show(g.tip, "new")
    assertTrue(not has(g, "~"), "red under: a footnote for a figure that is not on show\n" .. all(g))
    g.keys.alt = true
    g.tips.show(g.tip, "new")
    assertTrue(has(g, "~+5") and has(g, "~ worked out from a published formula"), all(g))
    g.cfg.estimates = false
    g.tips.show(g.tip, "new")
    assertTrue(not has(g, "~"), all(g))
end)

-- ── When it is drawn ──────────────────────────────────────────────────────────────────────────

test("tip_item_not_loaded: no block, then one of its own accord once the item is there", function()
    local g = open()
    g.stock.new.unloaded = true
    g.tips.show(g.tip, "new")
    assertEqual(#g.tip.lines, 1)
    g.m.__fireTimers()
    assertEqual(#g.tip.lines, 1)
    g.stock.new.unloaded = nil
    local shows = g.tip.shows
    g.m.__fireTimers()
    assertTrue(has(g, "+45"), all(g))
    assertEqual(g.tip.shows, shows + 1, "the tooltip makes room for the new lines")
    g.m.__fireTimers()
    assertEqual(select(2, all(g):gsub("Rating Master", "")), 1)
end)

test("tip: an item that never loads is given up, and a tooltip that moved on is left alone", function()
    local g = open()
    g.stock.new.unloaded = true
    g.tips.show(g.tip, "new")
    for _ = 1, 30 do g.m.__fireTimers() end
    assertEqual(#g.m.__timers(), 0)
    g.tips.show(g.tip, "ring")
    local lines = #g.tip.lines
    g.stock.new.unloaded = nil
    for _ = 1, 3 do g.m.__fireTimers() end
    assertEqual(#g.tip.lines, lines)
end)

test("tip: a link opened again is asked for afresh, however often it was asked for before", function()
    local g = open()
    local chat = g.tips.tooltip("ItemRefTooltip")
    g.stock.old.unloaded = true
    g.tips.show(chat, "new")
    for _ = 1, 30 do g.m.__fireTimers() end
    assertEqual(#g.m.__timers(), 0)
    chat:Hide()
    g.tips.show(chat, "new")
    g.stock.old.unloaded = nil
    g.m.__fireTimers()
    assertTrue(has(g, "Rating Master", chat), all(g, chat))
end)

test("tip_gear_change_drops_cache: the next fill is against what you wear now", function()
    local g = open()
    g.tips.show(g.tip, "new")
    assertEqual(row(g, "Mana").right, "+45")
    g.who.links[5] = "ring"
    g.stock.ring[2] = "INVTYPE_CHEST"
    g.m.__fire("PLAYER_EQUIPMENT_CHANGED")
    g.stock.ring[1][INT] = 12
    g.tips.show(g.tip, "new")
    assertEqual(row(g, "Mana").right, "+15")
end)

test("tip: your list edited, or the skin changed, shows on the next fill", function()
    local g = open()
    g.tips.show(g.tip, "new")
    local build = g.ns.Context.Get().build
    g.ns.db.profile.stats.lists = { [build] = { { key = "intellect", when = "always" }, { key = "mana", when = "never" } } }
    g.tips.show(g.tip, "new")
    assertEqual(row(g, "Intellect").right, "+3")
    assertEqual(row(g, "Mana"), nil)
end)

test("tip: the client's quality colors changed show on the next fill, on an item seen before", function()
    local g = open()
    g.tips.show(g.tip, "new")
    assertTrue(table.concat(g.tips.texts(g.tip), "\n"):find("|cff0000ffold|r", 1, true) ~= nil)
    g.m.ITEM_QUALITY_COLORS = { [3] = { r = 1, g = 0, b = 1 } }              -- a new table, as the client's ColorManager does
    g.tips.show(g.tip, "new")
    assertTrue(table.concat(g.tips.texts(g.tip), "\n"):find("|cffff00ffold|r", 1, true) ~= nil, "red under: the old color")
end)

test("tip: the same fill twice writes one block, and a repeat hover makes no garbage of ours", function()
    local g = open()
    g.tips.show(g.tip, "new")
    local lines = #g.tip.lines
    g.tips.repost(g.tip, "new")
    assertEqual(#g.tip.lines, lines)
    for _ = 1, 3 do g.tips.show(g.tip, "new") end
    local data = { type = 0, hyperlink = "new" }
    -- The double's own lines are garbage, so what is measured is the tooltip with its writing taken out.
    g.tip.AddLine, g.tip.AddDoubleLine = function() end, function() end
    g.m.C_Timer.After = function() end              -- the double queues every call; the library arms one a frame
    g.m.LibStub("LibKa0s-Core-1.0").PixelSize = function() return 1 end      -- the kit's stand-in makes 144 bytes a separator
    local wiped = {}
    g.tip.ClearLines = function(self) self.lines = wiped self:__fire("OnTooltipCleared") end
    local function hover() g.tip:ClearLines() g.tips.repost(g.tip, "new", data) end
    for _ = 1, 5 do hover() end
    collectgarbage("collect") collectgarbage("stop")
    local before = collectgarbage("count")
    for _ = 1, 500 do hover() end
    local grown = collectgarbage("count") - before
    collectgarbage("restart")
    -- One table may be resized once, by where its keys landed in memory (1.2 KB, seen in 2 runs of 44). The smallest
    -- thing a hover could leave, a closure or a short string, is 12 KB or more over 500.
    assertTrue(grown < 6, ("%.1f KB in 500 hovers"):format(grown))
end)

test("tip_reentry_guard: a tooltip filled while the answer is worked out gets nothing and breaks nothing", function()
    local g = open()
    local inner = 0
    g.onStats = function()
        inner = inner + 1
        if inner < 5 then g.tips.repost(g.tip, "ring") end
    end
    g.tips.show(g.tip, "new")
    assertTrue(inner > 0 and inner < 5, "it was asked " .. inner .. " times")
    assertEqual(select(2, all(g):gsub("Rating Master", "")), 1)
    assertEqual(row(g, "Mana").right, "+45")
end)

test("tip_forbidden_untouched: a forbidden tooltip, another addon's and a worn-item one are left alone", function()
    local g = open()
    g.tip.forbidden = true
    g.tips.show(g.tip, "new")
    assertEqual(#g.tip.lines, 1)
    for _, name in ipairs({ "ShoppingTooltip1", "SomeAddonsTooltip" }) do
        local other = g.tips.tooltip(name)
        g.tips.show(other, "new")
        assertEqual(#other.lines, 1, name)
    end
    local chat = g.tips.tooltip("ItemRefTooltip")
    g.tips.show(chat, "new")
    assertTrue(has(g, "Rating Master", chat), all(g, chat))
end)

test("tip: a link the game hides is left alone", function()
    local g = open()
    local restore = T.installSecretValue(g.m)
    g.tips.show(g.tip, "new", { type = 0, hyperlink = T.secret("new") })
    assertEqual(#g.tip.lines, 1)
    g.tips.show(g.tip, "new", { type = 0, guid = T.secret("Item-1"), hyperlink = "new" })
    restore()
    assertEqual(#g.tip.lines, 1)
end)

test("tip_disabled_writes_nothing: with the block off, the addon off or both on again", function()
    local g = open()
    g.cfg.enabled = false
    g.tips.show(g.tip, "new")
    assertEqual(#g.tip.lines, 1)
    g.cfg.enabled = true
    g.ns.SetByPath("enabled", false)
    g.tips.show(g.tip, "new")
    assertEqual(#g.tip.lines, 1)
    assertEqual((g.ns.ItemTip.Counters()), false)
    g.ns.SetByPath("enabled", true)
    g.tips.show(g.tip, "new")
    assertEqual(select(2, all(g):gsub("Rating Master", "")), 1, "red under: hooked twice after a second start")
end)

test("tip_visibility: General visibility decides on the hover, in a fight and out of one", function()
    local want = { always = "yes yes", inCombat = "no yes", outOfCombat = "yes no", never = "no no" }
    local g = open()
    for value, answer in pairs(want) do
        assertTrue(g.ns.SetByPath("visibility", value))
        local out = {}
        for i, fighting in ipairs({ false, true }) do
            g.who.fighting = fighting
            g.tips.show(g.tip, "new")
            out[i] = #g.tip.lines > 1 and "yes" or "no"
        end
        -- red under: a mayWrite in modules/ItemTip.lua that does not ask NS.MayShow
        assertEqual(table.concat(out, " "), answer, value)
    end
end)

-- ── The key ───────────────────────────────────────────────────────────────────────────────────

test("tip: the key refills a tooltip nobody else refills, out of combat alone", function()
    local g = open()
    g.tips.show(g.tip, "new")
    local function press(key, down) g.keys.shift = down == 1 g.m.__fire("MODIFIER_STATE_CHANGED", key, down) end
    press("LSHIFT", 1)
    assertEqual(g.tip.refreshes, 1)
    assertTrue(row(g, "Intellect") ~= nil, all(g))
    press("LSHIFT", 0)
    assertTrue(row(g, "Intellect") == nil, all(g))
    press("LCTRL", 1)
    assertEqual(g.tip.refreshes, 2, "another key")
    g.who.fighting = true
    press("LSHIFT", 1)
    assertEqual(g.tip.refreshes, 2)
    g.who.fighting = false
    g.tip.owner = { UpdateTooltip = function() end }
    press("RSHIFT", 1)
    assertEqual(g.tip.refreshes, 2, "a bag's button does it by itself")
end)

test("tip: the key leaves a tooltip alone when its owner wrote on it after the game, or we have nothing to say", function()
    local g = open()
    local function press(down) g.keys.shift = down == 1 g.m.__fire("MODIFIER_STATE_CHANGED", "LSHIFT", down) end
    g.tips.show(g.tip, "new")
    g.tip:AddLine("Shift-click to link")
    press(1)
    assertEqual(g.tip.refreshes, 0, "red under: the owner's line is wiped")
    assertTrue(has(g, "Shift-click to link"), all(g))
    press(0)
    g.tips.show(g.tip, "bag")
    press(1)
    assertEqual(g.tip.refreshes, 0, "nothing of ours could change")
    press(0)
    -- Built in pieces: what was written between them is in no list of the client's.
    g.tips.show(g.tip, "new")
    g.m.__fireHooks({ target = g.tip, name = "ProcessInfo" }, g.tip, { append = true })
    press(1)
    assertEqual(g.tip.refreshes, 0)
    press(0)
    g.tips.show(g.tip, "new")
    press(1)
    assertEqual(g.tip.refreshes, 1, "and the next one works again")
end)

test("tip: the key works under another addon's lines, and on a block that came late", function()
    local g = open()
    local function press(down) g.keys.shift = down == 1 g.m.__fire("MODIFIER_STATE_CHANGED", "LSHIFT", down) end
    -- Another addon's callback, after this one's: the client runs it again with every fill.
    g.m.TooltipDataProcessor.AddTooltipPostCall(0, function(tip) tip:AddLine("Another addon") end)
    g.tips.show(g.tip, "new")
    press(1)
    assertEqual(g.tip.refreshes, 1)
    assertTrue(row(g, "Intellect") ~= nil and has(g, "Another addon"), all(g))
    press(0)
    for _, late in ipairs({ false, true }) do
        local h = open()
        h.stock.new.unloaded = true
        h.tips.show(h.tip, "new")
        if late then h.tip:AddLine("Its owner's") end
        h.stock.new.unloaded = nil
        h.m.__fireTimers()
        assertTrue(has(h, "Rating Master"), all(h))
        h.keys.shift = true
        h.m.__fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
        assertEqual(h.tip.refreshes, late and 0 or 1)
    end
end)

test("tip: the client's words are made ready before the first hover", function()
    local g = open()
    local calls, steps = 0, 0
    g.ns.LineText.Step = function() steps = steps + 1 return steps == 3 end
    g.ns.LineText.Refresh = function() calls = calls + 1 return calls < 2 end
    local S = g.m.LibStub("LibKa0s-Stepper-1.0")
    -- red under: a timer from the login, which can start the work while everything else is starting (performance-§13)
    assertEqual(S.IdleState("RatingMaster:words"), "queued")
    for _ = 1, 3 do g.m.__fireTimers() end
    assertEqual(steps, 0, "not before the idle moment")
    S.RunIdle("RatingMaster:words")
    for _ = 1, 9 do g.m.__fireTimers() end
    assertEqual(steps, 3, "a few words a frame")
    assertEqual(calls, 2, "again while a word is awaited, and then no more")
end)

test("tip: a hover does not ask the skin for the same colors again, and a change of looks shows on the next one", function()
    local g = open()
    local Skin = g.m.LibStub("LibKa0s-Skin-1.0")
    local color, asked, red = Skin.Color, {}, nil
    Skin.Color = function(self, owner, token)
        asked[token] = (asked[token] or 0) + 1
        if red and token == "gtip.title" then return 1, 0, 0, 1 end
        return color(self, owner, token)
    end
    g.tips.show(g.tip, "new")
    asked = {}
    g.tips.show(g.tip, "new")
    local again = next(asked)
    red = true
    Skin:__NotifyLooks("RatingMaster")
    g.tips.show(g.tip, "new")
    local heading = g.tip.lines[row(g, "Rating Master").at].color
    assertEqual(heading[1], 1)
    assertEqual(heading[2], 0)
    assertEqual(again, nil)
end)

test("tip: standing down stops the learning of the client's words, and standing up goes on with it", function()
    local g = open()
    local steps = 0
    g.ns.LineText.Step = function() steps = steps + 1 return false end
    g.m.LibStub("LibKa0s-Stepper-1.0").RunIdle("RatingMaster:words")
    for _ = 1, 3 do g.m.__fireTimers() end
    assertTrue(steps > 0, "it had begun")
    g.ns.SetByPath("enabled", false)
    local before = steps
    for _ = 1, 3 do g.m.__fireTimers() end
    assertEqual(steps, before)
    g.ns.SetByPath("enabled", true)
    for _ = 1, 3 do g.m.__fireTimers() end
    assertTrue(steps > before, "it goes on")
end)

test("tip: on Retail the block shows Retail's stats", function()
    local g = open({ class = "MAGE", primary = 4, spec = 63, links = { [5] = "old" } }, "retail")
    g.tips.show(g.tip, "new")
    assertEqual(row(g, "Intellect").right, "+3")
    assertEqual(row(g, "Spell hit"), nil)
end)

test("tip_ratingbuster_line: with RatingBuster on, chat says once a session why each stat is explained twice", function()
    local function said(loaded)
        local ns, m = character("forever", { change = function(m)
            Tip.install(m)
            m.C_AddOns.IsAddOnLoaded = function(name) return loaded and name == "RatingBuster", loaded end
        end })
        ns.SetByPath("enabled", false)
        ns.SetByPath("enabled", true)
        local count = 0
        for _, line in ipairs(m.__printed()) do if line:find("RatingBuster", 1, true) then count = count + 1 end end
        return count
    end
    assertEqual(said(true), 1, "red under: none, or one more each time the addon is turned on")
    assertEqual(said(false), 0)
end)

test("tip: turned off before the idle moment, nothing is learned until it is on again", function()
    local g = open()
    local steps = 0
    g.ns.LineText.Step = function() steps = steps + 1 return false end
    g.ns.SetByPath("enabled", false)
    g.m.LibStub("LibKa0s-Stepper-1.0").RunIdle("RatingMaster:words")
    for _ = 1, 3 do g.m.__fireTimers() end
    -- red under: a learn that does not ask whether the addon is up, over a stepper without its `lifecycle`
    assertEqual(steps, 0)
    g.ns.SetByPath("enabled", true)
    for _ = 1, 3 do g.m.__fireTimers() end
    assertTrue(steps > 0, "the job is spent, so the start has a timer of its own")
end)

test("tip: a setting changed in any way counts for the next hover", function()
    local g = open()
    local ns, H = g.ns, g.ns.Helpers
    local function shows()
        g.tips.show(g.tip, "new")
        return has(g, "Rating Master")
    end
    local function hideAll() assertTrue(ns.SetByPath("visibility", "never")) end
    assertTrue(shows())
    -- red under: an announce that does not call NS.ReadLive
    hideAll()
    assertTrue(not shows(), "a write")
    ns.ApplyDefault(ns.FindSchemaRow("visibility"))
    assertTrue(shows(), "a default")
    ns.SetByPath("summary.enabled", false)
    assertTrue(not shows(), "a write in a group")
    -- red under: a reloadProfile that does not call NS.ReadLive
    ns.db:SetProfile("Other")
    assertTrue(shows(), "another profile")
    hideAll()
    ns.db:SetProfile("Third")
    assertTrue(shows(), "a new one")
    ns.db:CopyProfile("Other")
    assertTrue(not shows(), "a copy")
    ns.db:ResetProfile()
    assertTrue(shows(), "a reset")
    assertTrue(H ~= nil)
end)

test("tip: the key asks nothing of a tooltip whose owner may not be read", function()
    local g = open()
    local owner = setmetatable({}, { __index = function() error("forbidden", 0) end })
    g.tip.GetOwner = function() return owner end
    -- red under: the owner's field read outside the pcall
    assertEqual(g.ns.Compat.RefillsItself(g.tip), true, "so it is left alone")
end)

-- ── The names in color ────────────────────────────────────────────────────────────────────────

local function code(g, key, bright) return g.ns.StatColors.Code(key, bright) end

-- The line whose words are `left`, colors and all; its left side by default.
local function raw(g, left)
    local at = row(g, left)
    assertTrue(at ~= nil, left .. " is not in:\n" .. all(g))
    return g.tip.lines[at.at].left
end

test("summary_bright_and_dim, summary_off_item_bright: bright for what either item prints, dim for what comes of it", function()
    local g = open()
    g.tips.show(g.tip, "new")
    assertEqual(raw(g, "Spell hit"), code(g, "spellHit", true) .. "Spell hit|r")
    assertEqual(raw(g, "Mana"), code(g, "mana", false) .. "Mana|r")
    -- red under: only the hovered item asked; the spell crit is on the one that comes off
    assertEqual(raw(g, "Spell crit"), code(g, "spellCrit", true) .. "Spell crit|r")
    g.who.links[5] = nil
    g.m.__fire("PLAYER_EQUIPMENT_CHANGED", 5)
    g.tips.show(g.tip, "new")
    assertEqual(raw(g, "Spell crit"), code(g, "spellCrit", false) .. "Spell crit|r")
end)

test("summary_layouts: every layout has the names in color, and its figures as they were", function()
    local mana = "|cff569cbdMana|r"
    local g = open()
    for _, layout in ipairs({ "table", "bars" }) do
        g.cfg.layout = layout
        g.tips.show(g.tip, "new")
        assertEqual(raw(g, "Mana"), mana, layout)
        assertEqual(row(g, "Mana").right, "+45", layout)
    end
    g.cfg.layout = "gain"
    g.tips.show(g.tip, "new")
    local gain = table.concat(g.tips.texts(g.tip), "\n")
    assertTrue(gain:find("+45|r |cff569cbdmana|r,", 1, true) ~= nil, gain)
    g.cfg.layout, g.cfg.worn = "table", true
    g.tips.show(g.tip, "old")
    assertEqual(raw(g, "Mana"), mana, "the totals of a worn item")
    local two = open({ links = { [11] = "ringA", [12] = "ringB" } })
    two.tips.show(two.tip, "ring")
    assertEqual(raw(two, "Mana"), mana, "two places")
end)

test("summary_gain_breaks: the lists break where they did without colors", function()
    local function lines(on)
        local g = open()
        g.cfg.layout = "gain"
        g.keys.shift = true
        g.ns.SetByPath("colors.summary", on)
        g.tips.show(g.tip, "new")
        return all(g)
    end
    -- red under: the color codes counted as letters
    assertEqual(lines(true), lines(false))
end)

test("summary_switch: with the switch off every name is as it was", function()
    local g = open()
    g.ns.SetByPath("colors.summary", false)
    g.tips.show(g.tip, "new")
    assertEqual(raw(g, "Mana"), "Mana")
    assertEqual(raw(g, "Spell hit"), "Spell hit")
end)

test("summary_printed: lines, inputs and use effects count as printed, a bonus you do not have does not", function()
    local Printed = open().ns.StatColors.Printed
    local function item(more)
        more.stats, more.lines = more.stats or {}, more.lines or {}
        return more
    end
    local printed = Printed(item{ stats = { critPercent = 1, armor = 0 }, lines = {
        a = { gives = { { "stamina", 3 } } }, b = { gives = { { "spirit", 3 } }, set = "inactive" },
        c = { gives = { { "haste", 3 } }, set = "use" }, d = { gives = { { "health", 3 } }, set = "active" } } },
        { { off = { item{ stats = { intellect = 4 } } } }, { off = {} } })
    -- red under: a percentage the catalog keeps as an input, which is no row of the summary
    assertTrue(printed.crit and printed.spellCrit and printed.stamina and printed.haste and printed.health and printed.intellect)
    assertEqual(printed.spirit, nil)
    assertEqual(printed.armor, nil)
end)
