local _, NS = ...
-- defaults/StatLists.lua — which results the block shows, in which order and when (spec: "Defaults", §6.4).
--
--   StatLists.For(ctx) -> { { key, when }, ... }      yours for this build when you edited one, else the default
--   StatLists.Default(ctx) -> the same shape          every result this client has, each once
--   StatLists.Counts(key, ctx)                        whether an attribute does anything for this character
--   StatLists.Yours(map, ctx) -> table or nil         what you made for this build in one of the two maps kept by build
--   StatLists.None(map, ctx)                          what to keep there for a build that is to have nothing
--     when   "always" | "shift" (full detail) | "never"
--     ctx    Context.Get()'s: class, tree, build, primary, formulas
--
-- What a class and talent tree (WoW Forever) or main attribute (Retail) is played for is "always", at most eight; what
-- the class can use besides is "shift"; the rest is "never". An edited list is kept in the profile, at
-- `stats.lists[ctx.build]`. It is written whole, never in place: a new table is what tells the tooltip it moved.
--
-- Ours to choose, so there is no source to name. The talent trees stand in the client's order.

NS.StatLists = {}
local StatLists = NS.StatLists

StatLists.MOST_ALWAYS = 8

-- ── WoW Forever ───────────────────────────────────────────────────────────────────────────────

local CASTER = { "health", "mana", "manaRegen", "spellDamage", "spellHit", "spellCrit", "spellHaste" }
local HEALER = { "health", "mana", "manaRegen", "manaRegenResting", "healing", "spellCrit", "spellHaste" }
local MELEE = { "health", "attackPower", "hit", "crit", "haste", "expertise", "weaponDps" }
local SHOOTER = { "health", "mana", "rangedAttackPower", "rangedHit", "rangedCrit", "haste", "weaponDps" }
local SHIELD = { "health", "armor", "defense", "dodge", "parry", "block", "blockValue", "weaponDps" }
-- A weapon's own damage counts for nothing in a druid's forms.
local FERAL = { "health", "armor", "attackPower", "hit", "crit", "dodge" }

-- class -> what it is played for before it has a talent tree, then by tree.
local PLAYED = {
    WARRIOR = { any = MELEE, MELEE, MELEE, SHIELD },
    PALADIN = { any = MELEE, HEALER, SHIELD, MELEE },
    HUNTER = { any = SHOOTER },
    ROGUE = { any = MELEE },
    PRIEST = { any = CASTER, HEALER, HEALER, CASTER },
    SHAMAN = { any = CASTER, CASTER, MELEE, HEALER },
    MAGE = { any = CASTER },
    WARLOCK = { any = CASTER },
    DRUID = { any = CASTER, CASTER, FERAL, HEALER },
}

-- What a class has to have for a result to mean anything to it. A result with no row here is for everyone.
local NEEDS = {
    strength = "melee", attackPower = "melee", hit = "melee", crit = "melee", expertise = "melee", weaponSkill = "melee",
    weaponSpeed = "melee", haste = "melee", rangedAttackPower = "shots", rangedHit = "shots", rangedCrit = "shots",
    intellect = "mana", mana = "mana", manaRegen = "mana", manaRegenResting = "mana",
    spellDamage = "mana", spellHit = "mana", spellCrit = "mana", spellHaste = "mana", spellPenetration = "mana",
    holyDamage = "holy", fireDamage = "fire", natureDamage = "nature", frostDamage = "frost", shadowDamage = "shadow",
    arcaneDamage = "arcane", healing = "heals", parry = "parry", block = "shield", blockValue = "shield",
}

local function set(...)
    local out = {}
    for _, name in ipairs({ ... }) do out[name] = true end
    return out
end
local HAS = {
    WARRIOR = set("melee", "shots", "parry", "shield"),
    PALADIN = set("melee", "mana", "parry", "shield", "heals", "holy"),
    HUNTER = set("melee", "shots", "mana", "parry", "nature", "arcane"),
    ROGUE = set("melee", "shots", "parry"),
    PRIEST = set("mana", "heals", "holy", "shadow"),
    SHAMAN = set("melee", "mana", "parry", "shield", "heals", "nature", "fire", "frost"),
    MAGE = set("mana", "fire", "frost", "arcane"),
    WARLOCK = set("mana", "fire", "shadow"),
    DRUID = set("melee", "mana", "heals", "nature", "arcane"),
}

local function forever(ctx)
    local played, has = PLAYED[ctx.class], HAS[ctx.class]
    if not played then return MELEE, function() return true end end
    return played[ctx.tree or "any"] or played.any, function(key)
        return NEEDS[key] == nil or has[NEEDS[key]] == true
    end
end

-- ── Retail ────────────────────────────────────────────────────────────────────────────────────

local MAIN = { "strength", "agility", [4] = "intellect" }          -- the client's index of a main attribute
-- The main attribute of a class whose specialization is not known yet; Intellect for the rest.
local CLASS_MAIN = { WARRIOR = 1, PALADIN = 1, DEATHKNIGHT = 1, HUNTER = 2, ROGUE = 2, MONK = 2, DEMONHUNTER = 2 }
local PHYSICAL = { attackPower = true, weaponDps = true, weaponSpeed = true }
local CLASS_ONLY = {
    rangedAttackPower = set("HUNTER"), block = set("WARRIOR", "PALADIN", "SHAMAN"),
    parry = set("WARRIOR", "PALADIN", "DEATHKNIGHT", "HUNTER", "ROGUE", "MONK", "DEMONHUNTER", "SHAMAN"),
}
local ATTRIBUTE = { strength = true, agility = true, intellect = true }

local function mainOf(ctx) return MAIN[ctx.primary] or MAIN[CLASS_MAIN[ctx.class]] or "intellect" end

--- Whether a stat does anything for you: on Retail an attribute that is not your main one does nothing, as the character
--- sheet says. A gem's "Primary Stat" is read as all three, so whoever adds stats up asks here.
function StatLists.Counts(key, ctx)
    return ctx.formulas ~= nil or not ATTRIBUTE[key] or key == mainOf(ctx)
end

local function retail(ctx)
    local main = mainOf(ctx)
    local physical = main ~= "intellect"
    local always = { main, "stamina", "health", "crit", "haste", "mastery", "versatility", physical and "weaponDps" or nil }
    return always, function(key)
        if ATTRIBUTE[key] then return key == main end          -- another one does nothing for you
        if PHYSICAL[key] then return physical end
        if key == "mana" then return not physical end
        return CLASS_ONLY[key] == nil or CLASS_ONLY[key][ctx.class] == true
    end
end

-- ── The lists ─────────────────────────────────────────────────────────────────────────────────

--- @return table list
function StatLists.Default(ctx)
    local always, usable
    if ctx.formulas then always, usable = forever(ctx) else always, usable = retail(ctx) end
    local out, seen = {}, {}
    for _, key in ipairs(always) do
        out[#out + 1], seen[key] = { key = key, when = "always" }, true
    end
    for _, when in ipairs({ "shift", "never" }) do
        for _, row in ipairs(NS.Catalog.List()) do
            if not seen[row.key] and (usable(row.key) and "shift" or "never") == when then
                out[#out + 1] = { key = row.key, when = when }
            end
        end
    end
    return out
end

local WHEN = { always = true, shift = true, never = true }

-- An edited list as it can be used here: what this client does not have left out, and a result that came with a later
-- version added at the end, as the default has it.
local function whole(list, ctx)
    local out, seen = {}, {}
    for _, entry in ipairs(list) do
        if WHEN[entry.when] and not seen[entry.key] and NS.Catalog.Has(entry.key) and NS.Catalog.Get(entry.key).group then
            out[#out + 1], seen[entry.key] = { key = entry.key, when = entry.when }, true
        end
    end
    for _, entry in ipairs(StatLists.Default(ctx)) do
        if not seen[entry.key] then out[#out + 1] = entry end
    end
    return out
end

--- What you made for a build, in `stats.lists` or `upgrade.weights`: its own, or on WoW Forever what you made before the
--- first talent point, under the class alone. `false` says that a build has none and wants none of the class's.
--- @return table|nil
function StatLists.Yours(map, ctx)
    local own = map[ctx.build]
    if own == nil and ctx.formulas and ctx.class then own = map[ctx.class] end
    return type(own) == "table" and own or nil
end

--- What to keep for a build that is to have none: nothing, or `false` where the class's would come through.
function StatLists.None(map, ctx)
    if ctx.formulas and ctx.build ~= ctx.class and type(map[ctx.class]) == "table" then return false end
    return nil
end

--- @return table list
function StatLists.For(ctx)
    local edited = StatLists.Yours(NS.db.profile.stats.lists, ctx)
    return edited and whole(edited, ctx) or StatLists.Default(ctx)
end
