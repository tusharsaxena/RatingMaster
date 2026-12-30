local _, NS = ...
-- modules/Converter.lua — an item's stats and your character in, what they give you out (spec §4).
--
--   Converter.Convert(stats, ctx, opts) -> result
--     stats   an Item's (modules/Reader.lua)
--     ctx     Context.Get()'s
--     opts    { without = stats,    the stats you would take off first: leave out for "on top of what I wear"
--               item = Item }       the item itself, whose own weapon kind then counts for weapon skill
--     result  { [catalogKey] = { value, estimate, from = { { key, amount, value, spell }, ... } } }
--   Converter.HasEstimates()   whether any result can be an estimate, for the setting that marks them
--
-- `from` names what each part came from: the item's stat (`key`), the points printed on it (`amount`), the part
-- of the value it gave, and the talent's spell where one turned it into something else. A result nothing
-- gives, or this client or class does not have, is not there.
--
-- NOT EVERY CONVERSION IS A STRAIGHT LINE (the first 20 Stamina, Retail's diminishing returns), so each is what
-- you have with the item less what you have without it. For a swap, ask both items `without` the worn one:
--   total  = Convert(new,  ctx, { without = worn, item = new })
--   before = Convert(worn, ctx, { without = worn, item = worn })
-- and total less before is exactly what changes.
--
-- Every number is a client function's or comes from Blizzard's own interface code and data
-- (defaults/Formulas_Forever.lua, defaults/Talents_Forever.lua). A function the client lacks drops its line;
-- nothing is put in its place.

NS.Converter = {}
local Converter = NS.Converter
local Compat, Catalog = NS.Compat, NS.Catalog

local NONE = {}
local MANA = { mana = true, manaRegen = true, manaRegenResting = true }

local function noMana(ctx) return ctx.formulas ~= nil and ctx.formulas.NO_MANA[ctx.class] == true end

--- Whether any number can come from a published formula, which alone is an estimate.
function Converter.HasEstimates()
    if not NS.Context.Get().formulas then return false end           -- the talent rows are WoW Forever's
    for _, row in ipairs(NS.Talents_Forever.ROWS) do
        if row.estimate then return true end
    end
    return false
end

-- One part of one result.
local function add(run, key, value, from, amount, talent)
    if not value or value == 0 or not Catalog.Has(key) then return end
    if MANA[key] and noMana(run.ctx) then return end
    local row = run.result[key]
    if not row then
        row = { value = 0, estimate = false, from = {} }
        run.result[key] = row
    end
    row.value = row.value + value
    row.estimate = row.estimate or (talent ~= nil and talent.estimate == true)
    row.from[#row.from + 1] = { key = from, amount = amount, value = value, spell = talent and talent.spell or nil }
end

-- ── What the item prints ──────────────────────────────────────────────────────────────────────

local ATTRIBUTES = NS.Context.ATTRIBUTE_INDEX

local function printed(run)
    for key, amount in pairs(run.stats) do
        local row = Catalog.Get(key)
        if row and row.group and not row.rating and not ATTRIBUTES[key] then
            local factor = key == "armor" and run.raises.itemArmor or 1
            add(run, key, amount * factor, key, amount)
        end
    end
end

-- The stats that are no result of their own: a percentage printed as one, and the skill of one weapon kind.
local function inputs(run)
    local skill = NS.Context.BestSkill(run.stats, run.ctx, run.item)
    for _, input in ipairs(Catalog.Inputs()) do
        local amount = run.stats[input.key]
        if amount and (input.unit == "percent" or input.key == skill) then
            for _, key in ipairs(input.gives) do add(run, key, amount, input.key, amount) end
        end
    end
end

-- ── Ratings ───────────────────────────────────────────────────────────────────────────────────

local function percentOf(rating, points)
    if points <= 0 then return 0 end
    return Compat.Read("number", 1, "GetCombatRatingBonusForCombatRatingValue", rating, points)
end

local function ratings(run)
    for key, amount in pairs(run.stats) do
        local row = Catalog.Get(key)
        local have = row and row.rating and run.ctx.ratings[key]
        if have then
            local base = math.max(0, have - (run.without[key] or 0))
            local with, before = percentOf(row.rating, base + amount), percentOf(row.rating, base)
            local factor = key == "mastery" and run.ctx.masteryFactor or 1
            if with and before then add(run, key, (with - before) * factor, key, amount) end
        end
    end
end

-- ── Attributes ────────────────────────────────────────────────────────────────────────────────

-- What a client function gives for the item's points of an attribute, or its last known worth a point.
local function byClient(run, name, key)
    local base, points, index = run.base[key], run.points[key], ATTRIBUTES[key]
    if base then
        local with = Compat.Read("number", 1, name, index, base + points)
        local before = with and Compat.Read("number", 1, name, index, base)
        if before then return with - before end
    end
    local each = run.ctx.perPoint[name][key]
    return each and each * points
end

-- The change in a value that starts at 1 a point and is worth `each` past the first `first`.
local function pastFirst(run, key, first, each)
    local base = run.base[key]
    if not (base and each) then return nil end
    local function at(points) return math.min(first, points) + math.max(0, points - first) * each end
    return at(base + run.points[key]) - at(base)
end

-- Retail: an attribute that is not your specialization's main one does nothing, as its character sheet says.
local function counts(run, key)
    local ctx = run.ctx
    return ctx.formulas ~= nil or ctx.primary == nil or ctx.primary == ATTRIBUTES[key]
end

local function attackPower(run, key, amount)
    if not counts(run, key) then return end
    add(run, "attackPower", byClient(run, "GetAttackPowerForStat", key), key, amount)
    add(run, "rangedAttackPower", byClient(run, "GetRangedAttackPowerForStat", key), key, amount)
end

local GIVES = {}

function GIVES.strength(run, amount)
    attackPower(run, "strength", amount)
    local F, base = run.ctx.formulas, run.base.strength
    if not (F and base and F.SHIELD_CLASSES[run.ctx.class]) then return end
    local function at(points) return math.floor(points / F.STRENGTH_PER_BLOCK) end
    add(run, "blockValue", at(base + run.points.strength) - at(base), "strength", amount)
end

function GIVES.agility(run, amount)
    attackPower(run, "agility", amount)
    local ctx, points = run.ctx, run.points.agility
    -- Retail's character sheet gives Agility a dodge line for a tank whose main attribute it is.
    if ctx.formulas or (counts(run, "agility") and ctx.role == "TANK") then
        add(run, "dodge", ctx.dodgePerAgility and ctx.dodgePerAgility * points, "agility", amount)
    end
    if not ctx.formulas then return end
    add(run, "armor", points * ctx.formulas.ARMOR_PER_AGILITY, "agility", amount)
    local crit = byClient(run, "GetCritChanceFromStat", "agility")          -- a fraction, as the sheet reads it
    add(run, "crit", crit and crit * 100, "agility", amount)
    add(run, "rangedCrit", crit and crit * 100, "agility", amount)
end

function GIVES.stamina(run, amount)
    local F = run.ctx.formulas
    local health = pastFirst(run, "stamina", F and F.FIRST_POINTS or 0, run.ctx.healthPerStamina)
    add(run, "health", health, "stamina", amount)
end

function GIVES.intellect(run, amount)
    local F = run.ctx.formulas
    if not F then return end
    add(run, "mana", pastFirst(run, "intellect", F.FIRST_POINTS, F.MANA_PER_INTELLECT), "intellect", amount)
    local crit = byClient(run, "GetSpellCritChanceFromStat", "intellect")
    add(run, "spellCrit", crit and crit * 100, "intellect", amount)
end

function GIVES.spirit(run, amount)
    local ctx, points = run.ctx, run.points.spirit
    add(run, "manaRegenResting", ctx.manaPerSpirit and ctx.manaPerSpirit * points, "spirit", amount)
    add(run, "healthRegen", ctx.healthPerSpirit and ctx.healthPerSpirit * points, "spirit", amount)
end

local function attributes(run)
    for key in pairs(ATTRIBUTES) do
        local amount = run.stats[key]
        if amount then
            add(run, key, run.points[key], key, amount)
            GIVES[key](run, amount)
        end
    end
end

-- ── Talents ───────────────────────────────────────────────────────────────────────────────────

-- "regen" is Spirit's mana regen; the rest are attributes.
local function turned(run, what)
    if what ~= "regen" then return run.points[what], what end
    local each, points = run.ctx.manaPerSpirit, run.points.spirit
    return each and points and each * points, "spirit"
end

local function talents(run)
    for _, turn in ipairs(run.ctx.talents.turns) do
        local value, key = turned(run, turn.row.turns)
        if value then add(run, turn.row.into, value * turn.percent / 100, key, run.stats[key], turn.row) end
    end
end

-- A whole result raised by a percentage, its parts with it so they still add up.
local function raise(run, key, factor)
    local row = run.result[key]
    if not (row and factor) or factor == 1 then return end
    row.value = row.value * factor
    for _, part in ipairs(row.from) do part.value = part.value * factor end
end

-- ── The whole ─────────────────────────────────────────────────────────────────────────────────

--- @return table result
function Converter.Convert(stats, ctx, opts)
    opts = opts or NONE
    local run = { stats = stats, ctx = ctx, without = opts.without or NONE, item = opts.item,
                  raises = ctx.talents.raises, result = {}, points = {}, base = {} }
    for key in pairs(ATTRIBUTES) do
        local factor, have = run.raises[key] or 1, ctx.attributes[key]
        run.points[key] = stats[key] and stats[key] * factor
        run.base[key] = have and math.max(0, have - (run.without[key] or 0) * factor)
    end
    printed(run)
    inputs(run)
    ratings(run)
    attributes(run)
    talents(run)
    raise(run, "health", ctx.formulas and run.raises.health or ctx.healthFactor)
    raise(run, "mana", run.raises.mana)
    raise(run, "blockValue", run.raises.blockValue)
    return run.result
end
