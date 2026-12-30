local _, NS = ...
-- modules/Comparer.lua — an item against what you wear, and what the swap would change (spec §5).
--
--   Comparer.Compare(item, worn, ctx, opts) -> Comparison, or nil and why
--     item, worn   Items (modules/Reader.lua); worn is { [slot] = Item }, at least the slots Slots() names
--     ctx          Context.Get()'s
--     opts         { score = function(item, off) -> Upgrade|nil, off being the list of Items the swap takes off;
--                    spare = true when the item is known not to be the one you wear, though its link is the same }
--     why          "pending" when you wear something in a slot it needs and `worn` has no Item for it, so a
--                  slot is never called empty because its item could not be read; nil when your class can never
--                  use the item, or it is no gear
--   Comparer.Slots(item, ctx) -> the slots whose Items Compare may need, or nil when it would answer nil anyway
--
--   Comparer.Taken(off) -> { [catalogKey] = n }   what a list of Items gives together, for a swap
--
--   Comparison = {
--     mode      "single"  one item comes off
--               "pair"    it can take either of two worn items' place: one column each
--               "hands"   a two-hander takes both your main hand and off hand off
--               "empty"   nothing comes off, so every change is the item's own total
--               "worn"    you are wearing it: one column of totals, and no change in any row
--     against   what it is compared with: a SLOT_NAMES word, "twoHand", "bothHands" or "weapons"
--     notes     { "leavesOffhandEmpty" | "leavesMainhandEmpty" | "weaponAgainstMainHand", ... }
--     columns   { { slot, off = { Item, ... }, rows = { [catalogKey] = { total, change, estimate } },
--                   result, broken = { { text, sure }, ... }, upgrade = Upgrade|nil,
--                   use, lost = { ... } }, ... }
--     best      the better column's number; nil without a figure for both, or when they come out the same. A figure
--               without a percentage is of an item worth nothing or less, which is the one to replace
--   }
-- A stat neither side has is in no row. `result` is the item's own Convert answer in that swap, for where each
-- total comes from. `use` is what the item's "Use:" effect gives while it is up, { result, share }, and `lost` the same of
-- each item that comes off. Neither is in a row: it is not there all the time. `broken` is the set bonuses you have now and would lose; `sure` is false where the client's
-- text does not say how many pieces the bonus needs.
--
-- weaponAgainstMainHand: with two weapons coming off, damage per second and speed are your main hand's alone.
-- Adding two weapons' speeds is no speed, and an off hand's damage does not count in full.

NS.Comparer = {}
local Comparer = NS.Comparer
local Compat = NS.Compat

local MAIN, OFF, RANGED = 16, 17, 18
local BOTH_HANDS = { MAIN, OFF }
local WEAPON, ARMOR = 2, 4                       -- Enum.ItemClass
local WAND = 19                                  -- Enum.ItemWeaponSubclass
local NOTHING = {}

-- Equip location -> where it goes. The hands are worked out below.
local SLOTS = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 },
    INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 },
    INVTYPE_CLOAK = { 15 }, INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 },
    INVTYPE_THROWN = { RANGED }, INVTYPE_RELIC = { RANGED },
}
local HANDS = { INVTYPE_WEAPON = "either", INVTYPE_2HWEAPON = "main", INVTYPE_WEAPONMAINHAND = "main",
                INVTYPE_WEAPONOFFHAND = "off", INVTYPE_SHIELD = "off", INVTYPE_HOLDABLE = "off" }
local SHOTS = { INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true }

Comparer.SLOT_NAMES = {
    [1] = "head", [2] = "neck", [3] = "shoulder", [5] = "chest", [6] = "waist", [7] = "legs", [8] = "feet", [9] = "wrist",
    [10] = "hands", [11] = "finger", [12] = "finger", [13] = "trinket", [14] = "trinket", [15] = "back",
    [MAIN] = "mainHand", [OFF] = "offHand", [RANGED] = "ranged",
}

-- ── Can you ever use it ───────────────────────────────────────────────────────────────────────

local function usable(item, ctx)
    if item.barred then return false end
    local known = NS.Proficiency[Compat.ClientKey()]
    if not (known and ctx.class) then return true end
    if item.equipLoc == "INVTYPE_WEAPONOFFHAND" and known.offhand and not known.offhand[ctx.class] then return false end
    local kinds = (item.classID == WEAPON and known.weapon) or (item.classID == ARMOR and known.armor)
    local classes = kinds and kinds[item.subClassID]
    return not classes or classes[ctx.class] == true
end

-- ── Which hand, and whether it needs both ─────────────────────────────────────────────────────

-- "main" | "off" | "either" for what is held, nil for the rest. Retail holds bows, guns and wands in the main
-- hand; WoW Forever has a ranged slot.
local function handOf(item, ctx)
    if SHOTS[item.equipLoc] then return not ctx.formulas and "main" or nil end
    if item.equipLoc == "INVTYPE_2HWEAPON" and ctx.titansGrip then return "either" end
    return HANDS[item.equipLoc]
end

local function needsBothHands(item, ctx)
    if item.equipLoc == "INVTYPE_2HWEAPON" then return not ctx.titansGrip end
    return handOf(item, ctx) == "main" and SHOTS[item.equipLoc] == true and item.subClassID ~= WAND
end

local function slotsOf(item, ctx)
    if handOf(item, ctx) then return BOTH_HANDS end
    return SHOTS[item.equipLoc] and { RANGED } or SLOTS[item.equipLoc]
end

--- @return table|nil slots
function Comparer.Slots(item, ctx)
    return usable(item, ctx) and slotsOf(item, ctx) or nil
end

-- ── The swaps an item allows ──────────────────────────────────────────────────────────────────
-- A plan is { mode, against, notes, swaps = { { slot, off = { Item, ... } }, ... } }.

local function plan(mode, against, swaps, note)
    return { mode = mode, against = against, swaps = swaps, notes = { note } }
end

local function single(slot, worn, against, note)
    against = against or Comparer.SLOT_NAMES[slot]
    if not worn then return plan("empty", against, { { slot = slot, off = {} } }) end
    return plan("single", against, { { slot = slot, off = { worn } } }, note)
end

-- Whether wearing `have` rules out wearing `item` beside it: the same unique item, or both of a kind you may
-- have one of.
local function clash(item, have)
    local new, old = Compat.Uniqueness(item.link), Compat.Uniqueness(have.link)
    if new.unique and new.id ~= nil and new.id == old.id then return true end
    return new.limit == 1 and new.category ~= nil and new.category == old.category
end

-- One of two slots: the one a unique item is held to, else a free one, else both.
local function either(item, worn, first, second, against)
    local a, b = worn[first], worn[second]
    if a and clash(item, a) then return single(first, a) end
    if b and clash(item, b) then return single(second, b) end
    if not a then return single(first, nil) end
    if not b then return single(second, nil) end
    return plan("pair", against, { { slot = first, off = { a } }, { slot = second, off = { b } } })
end

local function twoHander(worn)
    local main, off = worn[MAIN], worn[OFF]
    if not (main and off) then
        if off then return plan("single", "offHand", { { slot = MAIN, off = { off } } }) end
        return single(MAIN, main)
    end
    return plan("hands", "bothHands", { { slot = MAIN, off = { main, off } } },
        main.classID == WEAPON and off.classID == WEAPON and "weaponAgainstMainHand" or nil)
end

-- Whether a second weapon can go in your off hand. Holding one already says yes where the client does not. With a shield
-- or anything else that is no weapon in it you fight with one, and a sword is not measured against that.
local function dualWields(worn, ctx)
    local off = worn[OFF]
    if off then return off.classID == WEAPON and ctx.dualWield ~= false end
    return ctx.dualWield == true
end

local function held(item, worn, ctx, hand)
    if needsBothHands(item, ctx) then return twoHander(worn) end
    local main = worn[MAIN]
    if main and needsBothHands(main, ctx) then
        if hand == "off" then return single(OFF, main, "twoHand", "leavesMainhandEmpty") end
        return single(MAIN, main, "twoHand", "leavesOffhandEmpty")
    end
    if hand == "either" and dualWields(worn, ctx) then return either(item, worn, MAIN, OFF, "weapons") end
    local slot = hand == "off" and OFF or MAIN
    return single(slot, worn[slot])
end

local function planFor(item, worn, ctx, slots, spare)
    for _, slot in ipairs(slots) do
        if not spare and ctx.worn[slot] == item.link then
            return plan("worn", Comparer.SLOT_NAMES[slot], { { slot = slot, off = { item } } })
        end
    end
    for _, slot in ipairs(slots) do
        if ctx.worn[slot] and not worn[slot] then return nil, "pending" end
    end
    local hand = handOf(item, ctx)
    if hand then return held(item, worn, ctx, hand) end
    if slots[2] then return either(item, worn, slots[1], slots[2], Comparer.SLOT_NAMES[slots[1]]) end
    return single(slots[1], worn[slots[1]])
end

-- ── What a swap changes ───────────────────────────────────────────────────────────────────────

--- The stats that come off, added up; a second weapon's own damage and speed left out. Read it, never write to it.
function Comparer.Taken(off)
    if not off[2] then return off[1] and off[1].stats or NOTHING end
    local out = {}
    for i, item in ipairs(off) do
        for key, amount in pairs(item.stats) do
            local ofTheWeapon = key == "weaponDps" or key == "weaponSpeed"
            if i == 1 or not (ofTheWeapon and out[key]) then out[key] = (out[key] or 0) + amount end
        end
    end
    return out
end

-- Two sums over the same numbers can miss each other by the last digit of a double.
local function whole(change) return math.abs(change) < 0.00001 and 0 or change end

local function rowsOf(new, old)
    local rows = {}
    for key, row in pairs(new) do
        local before = old[key]
        rows[key] = { total = row.value, change = whole(row.value - (before and before.value or 0)),
                      estimate = row.estimate or (before ~= nil and before.estimate) }
    end
    for key, before in pairs(old) do
        if not rows[key] then rows[key] = { total = 0, change = whole(-before.value), estimate = before.estimate } end
    end
    return rows
end

-- ── Set bonuses the swap would break ──────────────────────────────────────────────────────────

local function sameSet(a, b)
    if not (a and b) then return false end
    if a.id and b.id then return a.id == b.id end
    return a.name == b.name
end

-- How many pieces of the set the swap leaves you short.
local function lost(set, item, off)
    local n = sameSet(set, item.set) and -1 or 0
    for _, old in ipairs(off) do
        if sameSet(set, old.set) then n = n + 1 end
    end
    return n
end

-- An active bonus no longer says how many pieces it needs, only that you have enough. They are listed from the
-- fewest pieces up and none needs less than two, so the ith of k needs at least i + 1 and at most
-- worn - (k - i).
local function breaks(worn, short, into)
    local active = {}
    for _, row in ipairs(worn.uncounted) do
        if row.kind == "set" and row.active then active[#active + 1] = row.text end
    end
    local left = (worn.set.worn or 0) - short
    for i, text in ipairs(active) do
        if #active - i < short then into[#into + 1] = { text = text, sure = i + 1 > left } end
    end
end

local function broken(item, off)
    local out = {}
    for i, old in ipairs(off) do
        local seen = i > 1 and sameSet(old.set, off[1].set)
        local short = old.set and not seen and lost(old.set, item, off) or 0
        if short > 0 then breaks(old, short, out) end
    end
    return out
end

-- ── The whole ─────────────────────────────────────────────────────────────────────────────────

-- On top of what you have now, as an active one would be.
local function useOf(item, ctx)
    local use = item.use
    return use and { result = NS.Converter.Convert(use.stats, ctx), share = use.share } or nil
end

local function lostOf(off, ctx)
    local out = {}
    for _, item in ipairs(off) do out[#out + 1] = useOf(item, ctx) end
    return out
end

local function column(item, swap, ctx, score)
    local without = Comparer.Taken(swap.off)
    local result = NS.Converter.Convert(item.stats, ctx, { without = without, item = item })
    local before = NS.Converter.Convert(without, ctx, { without = without })
    return { slot = swap.slot, off = swap.off, result = result, rows = rowsOf(result, before),
             broken = broken(item, swap.off), use = useOf(item, ctx), lost = lostOf(swap.off, ctx), upgrade = score and score(item, swap.off) or nil }
end

local function wornColumn(item, swap, ctx)
    local result = NS.Converter.Convert(item.stats, ctx, { without = item.stats, item = item })
    local rows = {}
    for key, row in pairs(result) do rows[key] = { total = row.value, estimate = row.estimate } end
    return { slot = swap.slot, off = {}, result = result, rows = rows, broken = {}, use = useOf(item, ctx), lost = {} }
end

-- An Upgrade as one signed number, whichever way its percentage is signed. Without a percentage what comes off is worth
-- nothing or less, so it is the better one to replace: above any gain, and above any loss that has one.
local function signed(upgrade)
    if not upgrade then return nil end
    if upgrade.kind == "same" then return 0 end
    if not upgrade.percent then return upgrade.kind == "up" and math.huge or 0 end
    local size = math.abs(upgrade.percent)
    return upgrade.kind == "down" and -size or size
end

local function bestOf(columns)
    if not columns[2] then return nil end
    local a, b = signed(columns[1].upgrade), signed(columns[2].upgrade)
    if not (a and b) or a == b then return nil end
    return a > b and 1 or 2
end

--- @return table|nil comparison, string|nil why
function Comparer.Compare(item, worn, ctx, opts)
    local slots = Comparer.Slots(item, ctx)
    if not slots then return nil end
    local how, why = planFor(item, worn, ctx, slots, opts and opts.spare)
    if not how then return nil, why end
    local columns = {}
    for i, swap in ipairs(how.swaps) do
        columns[i] = how.mode == "worn" and wornColumn(item, swap, ctx) or column(item, swap, ctx, opts and opts.score)
    end
    return { mode = how.mode, against = how.against, notes = how.notes, columns = columns, best = bestOf(columns) }
end
