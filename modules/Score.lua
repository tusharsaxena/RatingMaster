local _, NS = ...
-- modules/Score.lua — the upgrade figure: how much better or worse one item is than what comes off (spec §6.5).
--
--   Score.Upgrade(item, off, cfg, ctx, quiet) -> Upgrade|nil, "pending"|nil
--     item, off   an Item (modules/Reader.lua) and the list of Items the swap takes off; empty for an empty slot
--     cfg         { source = "auto"|"pawn"|"weights"|"off", weights = { [ctx.build] = { [weight key] = n } },
--                   useEffects = false to leave "Use:" effects out }
--     Upgrade     { kind = "up"|"down"|"same"|"empty", percent, source = "pawn"|"weights" }
--     "pending"   Pawn is still starting up, or has not read an item yet: ask again
--   Score.Keys()                           what can be weighed on this client, { { key, label }, ... }
--   Score.ForPawn(points)                  { [our key] = n } by Pawn's own names
--   Score.ParseImport(text)                a Pawn scale string as { name, weights, skipped }, or nil and why
--   Score.ImportInto(weights, build, text) a new weights table with that build's replaced, and ParseImport's answer
--
-- The figure is (new less old) / old, and `percent` is never negative: `kind` says which way. Without an old value above
-- zero there is no percentage. When neither side is worth anything the source knows nothing about these items, and
-- there is no figure at all.
--
-- OWN WEIGHTS are per printed point (a point of rating, not a percentage) and add up: what counts for two
-- results is weighed once for each, so plain attack power is worth its Attack power weight plus its Ranged attack
-- power weight, and on WoW Forever plain hit its Hit weight plus its Ranged hit and Spell hit weights. An imported
-- scale is shared out so that the sum is Pawn's one weight (SHARED below). With two weapons coming off, damage per second and speed are the main hand's, as in the comparison.
-- LibKa0s's own scorer knows twelve stats and none of WoW Forever's spell stats, which is why
-- the wider list is here.

NS.Score = {}
local Score = NS.Score
local Compat, Catalog = NS.Compat, NS.Catalog
local L = NS.L

local NONE = {}
local SAME = 0.05                        -- percent; less than this would read as 0.0%

-- ── What an item is worth by your own weights ─────────────────────────────────────────────────

local SHOTS = { INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true }

-- Weighed beside "Weapon damage per second", which counts for either kind.
local KINDS = {
    { key = "meleeDps", label = L["Melee weapon damage per second"] },
    { key = "rangedDps", label = L["Ranged weapon damage per second"] },
}

-- Rating points that give the percentage an item prints; nil where the client cannot say.
local function pointsFor(rating, percent)
    local each = Compat.Read("number", 1, "GetCombatRatingBonusForCombatRatingValue", rating, 100)
    return each and each > 0 and percent * 100 / each or nil
end

local function addInput(into, input, amount)
    for _, key in ipairs(input.gives) do
        local points = amount
        if input.unit == "percent" then points = pointsFor(Catalog.Get(key).rating, amount) or 0 end
        into[key] = (into[key] or 0) + points
    end
end

-- The item's stats under the keys that can be weighed.
local function weighable(item, ctx)
    local out, skill = {}, NS.Context.BestSkill(item.stats, ctx, item)
    for key, amount in pairs(item.stats) do
        local row = Catalog.Get(key)
        if row and row.group and NS.StatLists.Counts(key, ctx) then
            out[key] = (out[key] or 0) + amount
        elseif row and not row.group and (row.unit == "percent" or key == skill) then
            addInput(out, row, amount)
        end
    end
    if out.weaponDps then out[SHOTS[item.equipLoc] and "rangedDps" or "meleeDps"] = out.weaponDps end
    return out
end

local function byWeights(item, weights, ctx)
    local points, sum = weighable(item, ctx), 0
    for key, weight in pairs(weights) do sum = sum + (points[key] or 0) * weight end
    return sum
end

function Score.Keys()
    local out = {}
    for _, row in ipairs(Catalog.List()) do
        -- Spirit's regen is a result alone: no item prints it.
        if row.key ~= "manaRegenResting" then out[#out + 1] = { key = row.key, label = row.label } end
        if row.key == "weaponDps" then
            for _, kind in ipairs(KINDS) do out[#out + 1] = kind end
        end
    end
    return out
end

-- ── Where the value comes from ────────────────────────────────────────────────────────────────

-- A value reader for one swap: function(items) -> number|nil, "pending"|nil, what the items are worth together.
-- What the items' "Use:" effects are worth, spread over all the time: the points to weigh, or nil.
local function averageOf(items, ctx, cfg)
    local average = cfg.useEffects ~= false and NS.UseEffect.Average(items)
    return average and weighable({ stats = average }, ctx) or nil
end

local function pawnReader(item, ctx, cfg)
    local scale = Compat.PawnScale(ctx, item.link)
    if not scale then return nil end
    return function(items)
        local sum = 0
        for _, one in ipairs(items) do
            local value = Compat.PawnValue(one.link, scale)
            -- Pawn never keeps an item it reads no stat on, so one of those is worth nothing, as by your own weights. Any
            -- other it has not read yet.
            if not value and next(one.stats) ~= nil then return nil, "pending" end
            sum = sum + (value or 0)
        end
        -- Pawn passes over every "Use:" line, so nothing is counted twice.
        local average = averageOf(items, ctx, cfg)
        return average and sum + (Compat.PawnWorth(Score.ForPawn(average), scale) or 0) or sum
    end
end

local function weightsReader(cfg, ctx)
    local weights = cfg.weights and NS.StatLists.Yours(cfg.weights, ctx)
    if not weights or next(weights) == nil then return nil end
    -- Several items are weighed as the comparison adds them up, so the figure and its rows say the same.
    return function(items)
        local first = items[1]
        local sum = byWeights({ stats = NS.Comparer.Taken(items), equipLoc = first.equipLoc, classID = first.classID,
                                subClassID = first.subClassID }, weights, ctx)
        for key, points in pairs(averageOf(items, ctx, cfg) or NONE) do sum = sum + points * (weights[key] or 0) end
        return sum
    end
end

-- The source in use and its reader; nil when there is none, and "pending" while Pawn starts up.
local function sourceFor(item, cfg, ctx)
    local want = cfg.source or "auto"
    if (want == "auto" or want == "pawn") and Compat.PawnLoaded() then
        if not Compat.PawnReady() then return nil, nil, "pending" end
        local read = pawnReader(item, ctx, cfg)
        if read then return "pawn", read end
    end
    if want == "auto" or want == "weights" then
        local read = weightsReader(cfg, ctx)
        if read then return "weights", read end
    end
    return nil
end

-- ── The figure ────────────────────────────────────────────────────────────────────────────────

local function figure(new, old, source)
    if new == 0 and old == 0 then return nil end
    local change = new - old
    if old > 0 then
        local percent = math.abs(change) / old * 100
        if percent < SAME then return { kind = "same", percent = 0, source = source } end
        return { kind = change > 0 and "up" or "down", percent = percent, source = source }
    end
    return { kind = (change > 0 and "up") or (change < 0 and "down") or "same", source = source }
end

local SOURCES = { pawn = "Pawn", weights = "your own weights" }

-- For the debug log, and written there only when it changes.
local function tell(source, why, want)
    local from = SOURCES[source] or (why and "nothing yet, Pawn is still starting up") or "nothing"
    NS.DebugChanged("score", "Score", "the figure comes from %s (set to %s)", from, want or "auto")
end

--- @param quiet boolean|nil no line in the debug log: the preview's samples have settings of their own
--- @return table|nil upgrade, string|nil why
function Score.Upgrade(item, off, cfg, ctx, quiet)
    cfg = cfg or NONE
    local source, read, why = sourceFor(item, cfg, ctx)
    if not quiet then tell(source, why, cfg.source) end
    if not source then return nil, why end
    if not off[1] then return { kind = "empty", source = source } end
    local new, whyNew = read({ item })
    if not new then return nil, whyNew end
    local old, whyOld = read(off)
    if not old then return nil, whyOld end
    return figure(new, old, source)
end

-- ── A Pawn scale string ───────────────────────────────────────────────────────────────────────
-- `( Pawn: v1: "name": Key=value, ... )`, the text Pawn's own Export gives.

local PAWN = {
    Strength = "strength", Agility = "agility", Stamina = "stamina", Intellect = "intellect", Spirit = "spirit",
    Health = "health", Mana = "mana", Mp5 = "manaRegen", Hp5 = "healthRegen", Armor = "armor",
    Rap = "rangedAttackPower", ExpertiseRating = "expertise",
    Dps = "weaponDps", MeleeDps = "meleeDps", RangedDps = "rangedDps",
    SpellDamage = "spellDamage", Healing = "healing", HolySpellDamage = "holyDamage", FireSpellDamage = "fireDamage",
    NatureSpellDamage = "natureDamage", FrostSpellDamage = "frostDamage", ShadowSpellDamage = "shadowDamage",
    ArcaneSpellDamage = "arcaneDamage", SpellHitRating = "spellHit", SpellCritRating = "spellCrit",
    SpellHasteRating = "spellHaste", SpellPenetration = "spellPenetration",
    DefenseRating = "defense", DodgeRating = "dodge", ParryRating = "parry", BlockRating = "block", BlockValue = "blockValue",
    FireResist = "fireResist", NatureResist = "natureResist", FrostResist = "frostResist", ShadowResist = "shadowResist",
    ArcaneResist = "arcaneResist",
    MasteryRating = "mastery", Versatility = "versatility", Leech = "leech", Avoidance = "avoidance", MovementSpeed = "speed",
}

-- One Pawn stat that is several weights here. Ours add up on such an item, so only what the string's own weights for
-- `less` leave over is shared out between `into`. Pawn's HitRating is plain hit, which is spell hit here too: with
-- "HitRating=2, SpellHitRating=0.5" the rest, 1.5, goes to Hit and plain hit is worth 2 again. When the spell weight is
-- the larger one, plain hit is worth that and no more.
local SHARED = {
    { key = "Ap", into = { "attackPower" }, less = { "rangedAttackPower" } },
    { key = "HitRating", into = { "hit" }, less = { "spellHit" } },
    { key = "CritRating", into = { "crit" }, less = { "spellCrit" } },
    { key = "HasteRating", into = { "haste" }, less = { "spellHaste" } },
    { key = "SpellPower", into = { "spellDamage", "healing" }, less = { "spellDamage", "healing" } },
    { key = "AllResist", into = { "fireResist", "natureResist", "frostResist", "shadowResist", "arcaneResist" },
      less = { "fireResist", "natureResist", "frostResist", "shadowResist", "arcaneResist" } },
}
-- Points under our keys as Pawn names them. It has one name for what counts for every kind of attack, and an effect on
-- ranged hit or crit alone has none.
local WHOLE = { { "Ap", "attackPower", "rangedAttackPower" }, { "HitRating", "hit", "rangedHit", "spellHit" },
                { "CritRating", "crit", "rangedCrit", "spellCrit" }, { "HasteRating", "haste", "spellHaste" },
                { "SpellPower", "spellDamage", "healing" },
                { "AllResist", "fireResist", "natureResist", "frostResist", "shadowResist", "arcaneResist" } }
local pawnName

-- What every part of the row has: the part of the points that Pawn's one name stands for.
local function inCommon(left, row)
    local least
    for i = 2, #row do
        local n = left[row[i]]
        if not n and Catalog.Has(row[i]) then return nil end
        if n and (not least or n < least) then least = n end
    end
    return least
end

function Score.ForPawn(points)
    if not pawnName then
        pawnName = { attackPower = "Ap", hit = "HitRating", crit = "CritRating", haste = "HasteRating" }
        for name, key in pairs(PAWN) do pawnName[key] = name end
    end
    local out, left = {}, {}
    for key, n in pairs(points) do left[key] = n end
    for _, row in ipairs(WHOLE) do
        local n = inCommon(left, row)
        if n then
            out[row[1]] = n
            for i = 2, #row do
                local rest = (left[row[i]] or n) - n
                left[row[i]] = rest ~= 0 and rest or nil
            end
        end
    end
    for key, n in pairs(left) do
        if pawnName[key] then out[pawnName[key]] = (out[pawnName[key]] or 0) + n end
    end
    return out
end

local ABOUT = { Class = true, Spec = true }   -- who the scale is for, not a stat

local function known(key) return key ~= nil and (Catalog.Has(key) or key == "meleeDps" or key == "rangedDps") end

local function share(out, row, value)
    if not known(row.into[1]) then return false end
    local taken = 0
    for _, key in ipairs(row.less) do taken = taken + (out.weights[key] or 0) end
    value = value - taken
    if taken ~= 0 and value <= 0 then return true end      -- a weight below zero of its own is kept
    for _, key in ipairs(row.into) do out.weights[key] = (out.weights[key] or 0) + value / #row.into end
    return true
end

local function readPairs(body)
    local given, skipped = {}, {}
    for pair in (body .. ","):gmatch("([^,]*),") do
        local key, value = pair:match("^%s*([%a_][%w_]*)%s*=%s*(%S+)%s*$")
        local amount = value and value:find("^%-?[%d%.]+$") and tonumber(value) or nil
        if key and not ABOUT[key] and amount ~= 0 then
            given[key] = amount
            if not amount then skipped[#skipped + 1] = key end
        end
    end
    return given, skipped
end

--- @return table|nil parsed, string|nil why "empty" | "format" | "noStats"
function Score.ParseImport(text)
    if type(text) ~= "string" or not text:find("%S") then return nil, "empty" end
    local name, body = text:match('^%s*%(%s*Pawn%s*:%s*v1%s*:%s*"([^"]*)"%s*:(.-)%)%s*$')
    if not name then return nil, "format" end
    local given, skipped = readPairs(body)
    local out = { name = name, weights = {}, skipped = skipped }
    local shared = {}
    for _, row in ipairs(SHARED) do shared[row.key] = row end
    for key, value in pairs(given) do
        if known(PAWN[key]) then
            out.weights[PAWN[key]] = value
        elseif not shared[key] then
            skipped[#skipped + 1] = key
        end
    end
    for _, row in ipairs(SHARED) do
        local value = given[row.key]
        if value and not share(out, row, value) then skipped[#skipped + 1] = row.key end
    end
    table.sort(skipped)
    if next(out.weights) == nil then return nil, "noStats" end
    return out
end

--- Never changes the table it is given: a settings write is what tells modules/Answer.lua the weights moved.
--- @return table|nil weights, table|string parsedOrWhy
function Score.ImportInto(weights, build, text)
    local parsed, why = Score.ParseImport(text)
    if not parsed then return nil, why end
    local out = {}
    for key, list in pairs(weights or NONE) do out[key] = list end
    out[build] = parsed.weights
    return out, parsed
end
