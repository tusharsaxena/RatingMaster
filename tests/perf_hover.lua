-- tests/perf_hover.lua — the hover scenarios of tests/perf.lua: hover_first, hover_bag_sweep, gear_change, hover_repeat
-- and words_step (the client's strings learned after the start). Not a suite.
--
--   dofile("tests/perf_hover.lua")(B, PB, newAddon) -> rows for the orientation table, each { name, iters, fn, api }
--     newAddon(change) -> ns, mock    a fresh addon, enabled, `change` run on its mock before any file loads
--
-- THE CHARACTER is made up (tests/character.lua): a level 60 mage who wears something in every slot, with weights of
-- their own so that the upgrade figure is worked out, and on WoW Forever a talent tree of 150 talents. Every string the
-- catalog asks the client for is there: the real words of tests/fixture_item_strings.lua, the rest made up.
--
-- THE TOOLTIP keeps its line tables and is given the game's lines again on every hover, so it makes next to no garbage
-- of its own and the bytes are the addon's. The client's own answers are garbage in the game too and are counted.

local STRINGS = dofile("tests/fixture_item_strings.lua").enUS
local Tip = dofile("tests/mock_tooltip.lua")

local FEW = 8                                             -- in one iteration of hover_first and gear_change
local HOVERS = 500                                        -- in one iteration of hover_repeat
local TREE = 150                                          -- talents on the made-up tree
local TYPES = { None = 0, ItemEnchantmentPermanent = 15, DisabledLine = 42, ItemSpellTriggerOnUse = 44, ItemSpellTriggerOnEquip = 45 }

-- ── The client's strings ──────────────────────────────────────────────────────────────────────

-- A made-up string for each name the catalog asks for and the fixture has not got.
local function inventStrings(ns, m)
    local n = 0
    local function invent(name, format)
        if STRINGS[name] or m[name] then return end
        n = n + 1
        m[name] = format:gsub("@", "Trait " .. string.char(65 + n % 26, 65 + math.floor(n / 26)))
    end
    for _, list in ipairs({ ns.Catalog.List(), ns.Catalog.Inputs() }) do
        for _, row in ipairs(list) do
            for _, stat in ipairs(row.stats) do
                invent(stat, "@")
                local sentence = stat:match("^(ITEM_MOD_.*)_SHORT$")
                if sentence then invent(sentence, "Increases your @ by %%s.") end
            end
            for _, line in ipairs(row.lines) do
                invent(type(line) == "table" and line[1] or line, "Equip: Increases @ by up to %%1$d and more by up to %%2$d.")
            end
        end
    end
end

-- ── The items ─────────────────────────────────────────────────────────────────────────────────

local INT, STA, CRIT = "ITEM_MOD_INTELLECT_SHORT", "ITEM_MOD_STAMINA_SHORT", "ITEM_MOD_CRIT_RATING_SHORT"
local CLOTH, STAFF, DAGGER, ORB, WAND = { 4, 1 }, { 2, 10 }, { 2, 15 }, { 4, 0 }, { 2, 19 }

-- { equip location, class and subclass }: what a bag holds, in turn.
local KINDS = {
    { "INVTYPE_ROBE", CLOTH }, { "INVTYPE_FINGER", ORB }, { "INVTYPE_TRINKET", ORB }, { "INVTYPE_2HWEAPON", STAFF },
    { "INVTYPE_HEAD", CLOTH }, { "INVTYPE_WEAPON", DAGGER }, { "INVTYPE_LEGS", CLOTH }, { "INVTYPE_HOLDABLE", ORB },
    { "INVTYPE_CLOAK", CLOTH }, { "INVTYPE_NECK", ORB },
}
local WORN = {
    [1] = KINDS[5], [2] = KINDS[10], [3] = { "INVTYPE_SHOULDER", CLOTH }, [5] = KINDS[1], [6] = { "INVTYPE_WAIST", CLOTH },
    [7] = KINDS[7], [8] = { "INVTYPE_FEET", CLOTH }, [9] = { "INVTYPE_WRIST", CLOTH }, [10] = { "INVTYPE_HAND", CLOTH },
    [11] = KINDS[2], [12] = KINDS[2], [13] = KINDS[3], [14] = KINDS[3], [15] = KINDS[9], [16] = KINDS[6], [17] = KINDS[8],
    [18] = { "INVTYPE_RANGEDRIGHT", WAND },
}

-- An item with stats, two equip effects, an enchant, a use effect and a set. Its numbers are its own.
local function makeItem(id, kind)
    local link = ("|cff0070dd|Hitem:%d::::::::60:::::|h[Made-up Item %d]|h|r"):format(id, id)
    local int, sta, crit, armor, power = 5 + id % 17, 4 + id % 13, 6 + id % 11, 40 + id, 9 + id % 23
    local texts = {
        "Made-up Item " .. id, "Soulbound", ("%d Armor"):format(armor), ("+%d Intellect"):format(int), ("+%d Stamina"):format(sta),
        { "+8 Stamina", TYPES.ItemEnchantmentPermanent }, "Durability 80 / 80", "Requires Level 60",
        { ("Equip: Increases your critical strike by %d."):format(crit), TYPES.ItemSpellTriggerOnEquip },
        { ("Equip: Increases damage and healing done by magical spells and effects by up to %d."):format(power),
          TYPES.ItemSpellTriggerOnEquip },
        { "Use: Restores some mana, now and then.", TYPES.ItemSpellTriggerOnUse },
        " ", "Made-up Garb (1/3)", "  Made-up Leggings", "  Made-up Boots", "  Made-up Vest",
        "(3) Set: Improves spell hit by 20.",
    }
    local lines, shown = {}, {}
    for i, text in ipairs(texts) do
        if type(text) ~= "table" then text = { text } end
        lines[i], shown[i] = { leftText = text[1], type = text[2] or 0 }, text[1]
    end
    return { link = link, kind = kind, stats = { [INT] = int, [STA] = sta, [CRIT] = crit, RESISTANCE0_NAME = armor },
             data = { type = 0, lines = lines }, shown = shown, fill = { type = 0, id = id, hyperlink = link } }
end

-- ── The game ──────────────────────────────────────────────────────────────────────────────────

-- The tooltip double, with its line tables kept from one hover to the next.
local function keepLines(tip)
    local kept, add = {}, tip.AddDoubleLine
    local function line(self, left, right)
        local n = #self.lines + 1
        if not kept[n] then
            add(self, left, right)
            kept[n] = self.lines[n]
        end
        local one = kept[n]
        one.left, one.right = left, right
        self.lines[n] = one
    end
    function tip:AddLine(left) line(self, left, nil) end
    tip.AddDoubleLine = line
    function tip:ClearLines()
        for n = #self.lines, 1, -1 do self.lines[n] = nil end
        self:__fire("OnTooltipCleared")
    end
end

local function client(g)
    return function(m)
        for name, text in pairs(STRINGS) do m[name] = text end
        g.tips = Tip.install(m)
        m.Enum.TooltipDataLineType = TYPES
        m.C_Item.GetItemInfo = function(link)
            local item = g.items[link]
            if not item then return nil end
            return link, link, 3, 60, 60, "", "", 1, item.kind[1], 1, 1, item.kind[2][1], item.kind[2][2], 1, 0, nil
        end
        m.C_Item.GetItemInfoInstant = function(link)
            local kind = g.items[link].kind
            return 1, "", "", kind[1], 1, kind[2][1], kind[2][2]
        end
        m.C_Item.GetItemStats = function(link) return g.items[link].stats end
        m.C_TooltipInfo = { GetHyperlink = function(link) return g.items[link].data end }
        m.C_Spell = { GetSpellDescription = function(id)
            return "Improves trait " .. tostring(id):gsub("%d", function(d) return string.char(97 + d) end) .. " by 1%."
        end }
        local nodes = {}
        for node = 1, TREE do nodes[node] = node end
        for spell in pairs(g.who.talents) do nodes[#nodes + 1] = spell end
        m.C_Traits.GetTreeNodes = function() return nodes end
    end
end

-- A game with this character, a tooltip, and thirty items in the bags.
local function open(PB, newAddon)
    local forever = os.getenv("KA0S_KIT_CLIENT") == "forever"
    local g = { items = {}, bag = {}, who = { race = "Gnome", links = {},
        talents = { [11232] = 5, [28574] = 3, [18462] = 3 } } }              -- defaults/Talents_Forever.lua's mage rows
    if not forever then g.who.spec, g.who.primary, g.who.role = 63, 4, "DAMAGER" end
    local function own(id, kind)
        local item = makeItem(id, kind)
        g.items[item.link] = item
        return item
    end
    for slot, kind in pairs(WORN) do g.who.links[slot] = own(100 + slot, kind).link end
    for i = 1, 30 do g.bag[i] = own(200 + i, KINDS[(i - 1) % #KINDS + 1]) end
    g.other = own(300, KINDS[1]).link                                       -- the chest a change of gear puts on
    _G.RTM_TEST = { enableAddon = function(opts) return newAddon(opts.mock) end }
    g.who.change = client(g)
    g.ns, g.m = dofile("tests/character.lua")(forever and "forever" or "retail", g.who)
    _G.RTM_TEST = nil
    inventStrings(g.ns, g.m)
    g.ns.addon:CancelAllTimers()                                            -- the words are learned by the scenarios
    g.m.C_Timer.After = function() end                                      -- the double queues every call of the library's
    g.m.LibStub("LibKa0s-Core-1.0").PixelSize = function() return 1 end     -- the kit's stand-in makes 144 bytes a separator
    g.ns.db.profile.upgrade.weights = { [g.ns.Context.Get().build] = { intellect = 1, stamina = 0.5, crit = 0.7 } }
    g.tip = g.tips.tooltip("GameTooltip")
    keepLines(g.tip)
    g.tip:Show()
    g.api = PB.countCalls(g.m)
    return g
end

local function hover(g, item)
    g.tip.link = item.link
    g.tip:ClearLines()
    for _, text in ipairs(item.shown) do g.tip:AddLine(text) end
    g.tips.repost(g.tip, item.link, item.fill)
end

-- A scenario that writes nothing measures nothing.
local function check(g, item)
    hover(g, item)
    local added, written = #g.tip.lines - #item.shown, 0
    for i, text in ipairs(item.shown) do written = written + (g.tip.lines[i].left ~= text and 1 or 0) end
    if added < 5 or written < 2 then error(("a hover added %d lines and wrote on %d"):format(added, written)) end
end

return function(B, PB, newAddon, ceilings)
    local g = open(PB, newAddon)
    local ns, bag, counters = g.ns, g.bag, { api = g.api.count }
    local LineText, Answer = ns.LineText, ns.Answer

    -- The client's strings, a few rows of the catalog a frame. The largest step is the frame.
    B:stepped("words_step", LineText.Step, { counters = counters, ceilings = ceilings.words_step })

    for _, item in ipairs(bag) do check(g, item) end

    -- FEW IN ONE. A hover is so short that one pause of the machine is many of it, so an iteration is several and its budget
    -- as many times 2 ms. Eight are the frame budget itself.

    -- Nothing about any item is kept: the item and what you wear in its slot are read, converted, compared and scored.
    B:frame("hover_first", function()
        for _ = 1, FEW do
            Answer.Drop()
            hover(g, bag[1])
        end
    end, { iters = 20, budget = 2 * FEW, counters = counters, ceilings = ceilings.hover_first })

    -- One pass over thirty items in the bags, none of them seen since the last change of gear.
    B:frame("hover_bag_sweep", function() for _, item in ipairs(bag) do hover(g, item) end end,
        { iters = 10, budget = 2 * #bag, setup = Answer.Drop, counters = counters, ceilings = ceilings.hover_bag_sweep })

    -- Another chest is put on, the new totals come, and the tooltip is filled again: the character and every slot are read
    -- again, then the item and the new chest.
    local worn = g.who.links[5]
    B:frame("gear_change", function()
        for _ = 1, FEW do
            g.who.links[5] = g.who.links[5] == worn and g.other or worn
            ns.addon:OnCharacterChanged("PLAYER_EQUIPMENT_CHANGED", 5)
            ns.addon:OnCharacterValues("UNIT_STATS", "player")
            hover(g, bag[1])
        end
    end, { iters = 20, budget = 2 * FEW, counters = counters, ceilings = ceilings.gear_change })

    -- The bags again and again. One table of the library's or ours may be resized once, by where its keys landed in memory
    -- (1.2 KB in all); the least a hover could leave, 24 bytes each, is 12 KB over the 500.
    local function again() for i = 1, HOVERS do hover(g, bag[i % #bag + 1]) end end
    for _ = 1, 3 do again() end
    B:frame("hover_repeat", again,
        { iters = 20, budget = 0.1 * HOVERS, counters = counters, ceilings = ceilings.hover_repeat })
    check(g, bag[1])

    return {
        { "hoverRepeatOff", 2000, function() ns.Perf.on = false hover(g, bag[1]) end },
        { "hoverRepeatOn", 2000, function() ns.Perf.on = true hover(g, bag[1]) ns.Perf.on = false end },
        { "tooltipFillOnly", 2000, function()
            g.tip:ClearLines()
            for _, text in ipairs(bag[1].shown) do g.tip:AddLine(text) end
        end },
        { "itemFirstAnswer", 500, function() Answer.Drop() Answer.For(bag[1].link) end },
        { "itemFirstHover", 500, function() Answer.Drop() hover(g, bag[1]) end },
        { "characterRead", 500, function() ns.Context.Invalidate() ns.Context.Get() end },
    }, g.api
end
