local _, NS = ...
-- modules/Context.lua — your character, as the converter needs it: what the client last said in plain numbers.
--
--   Context.Get() -> ctx        one table, kept and refreshed; read it, never write to it
--   Context.Signature() -> string   changes with your gear, talents, specialization, role or level, and once more
--                               when the numbers have caught up with that change. A buff does not change it. A
--                               result kept under one signature holds until it changes
--   Context.Invalidate()        read everything again on the next ask
--   Context.MayBeYou(unit)      whether a unit event can be about you
--
-- ctx = {
--   class, race, level                    "MAGE", "Gnome", 60
--   spec, primary                         Retail: specialization id, the main attribute's index
--   tree                                  WoW Forever: the talent tree with the most of your points; nil on a tie
--   role                                  "TANK" | "HEALER" | "DAMAGER"
--   build                                 "MAGE:63" or "MAGE:2", the class alone without either: what your own
--                                         weights are kept under
--   dualWield, titansGrip                 a weapon fits your off hand; a two-hander does (Retail's Fury)
--   formulas                              NS.Formulas_Forever on WoW Forever, nil on Retail
--   attributes = { [key] = n }            your totals, gear and buffs included
--   ratings = { [key] = n }               your rating points, by the catalog row that has a `rating`
--   perPoint = { [name] = { [key] = n } } what one more point gives, by a client function's name; the
--                                         converter's stand-in while that function answers secrets
--   healthPerStamina, healthFactor, dodgePerAgility, manaPerSpirit, healthPerSpirit, masteryFactor
--   talents = { raises = { [what] = factor }, turns = { row and its percentage } }
--   skills = { [input key] = true }       the weapon skills of the weapons you wear
--   worn = { [slot] = link }
--   partial                               a value has never been read outside combat, or not at all
-- }
--
-- SECRETS. A character's values can be secret in combat, and some answer differently there. So a value read
-- outside combat is kept through the fight, a secret never replaces it, and leaving combat reads it again.
--
-- SETTLING. The game says what changed before it says your new totals, and a fight holds them back until it ends. In
-- between, new gear stands beside old numbers. The signature says so, so what was worked out then is not kept.

NS.Context = {}
local Context = NS.Context
local Compat = NS.Compat

local ATTRIBUTES = { "strength", "agility", "stamina", "intellect", "spirit" }      -- UnitStat's order
Context.ATTRIBUTE_INDEX = {}
for index, key in ipairs(ATTRIBUTES) do Context.ATTRIBUTE_INDEX[key] = index end

local BY_STAT = {
    GetAttackPowerForStat = { "strength", "agility" },
    GetRangedAttackPowerForStat = { "strength", "agility" },
    GetCritChanceFromStat = { "agility" },
    GetSpellCritChanceFromStat = { "intellect" },
}
local STEP = 100                         -- points one slope is measured over, so rounding hardly shows
local FOREVER = { "forever" }
local FIRST_SLOT, LAST_SLOT = 1, 19
local WEAPON_SLOTS = { 16, 17, 18 }

local ctx = { attributes = {}, ratings = {}, perPoint = {}, talents = { raises = {}, turns = {} }, skills = {}, worn = {} }
for name in pairs(BY_STAT) do ctx.perPoint[name] = {} end

local stale, changed = true, true        -- the values, and what the signature is made of
local settling = false                   -- something changed, and the numbers since are not known to be right
local told, retold = nil, true           -- your talents as last read, and whether they may be others since
local signature
local parts = {}                         -- the signature's, the last two being partial and settling

-- One value into its place. A secret, or anything read in a fight, never replaces a value already there.
local function keep(into, key, value, why)
    local fighting = Compat.InCombatLockdown()
    if into[key] ~= nil and (why == "secret" or fighting) then return end
    if why == "secret" or (fighting and value ~= nil) then ctx.partial = true end
    into[key] = value
end

local function readNumbers()
    for index, key in ipairs(ATTRIBUTES) do
        keep(ctx.attributes, key, Compat.Read("number", 2, "UnitStat", "player", index))
    end
    for _, row in ipairs(NS.Catalog.List()) do
        if row.rating then keep(ctx.ratings, row.key, Compat.Read("number", 1, "GetCombatRating", row.rating)) end
    end
    keep(ctx, "healthPerStamina", Compat.Read("number", 1, "UnitHPPerStamina", "player"))
    keep(ctx, "masteryFactor", Compat.Read("number", 2, "GetMasteryEffect"))
    if not ctx.formulas then keep(ctx, "healthFactor", Compat.Read("number", 1, "GetUnitMaxHealthModifier", "player")) end
end

local function slope(name, key)
    local index, have = Context.ATTRIBUTE_INDEX[key], ctx.attributes[key]
    if not have then return nil end
    local low, why = Compat.Read("number", 1, name, index, have)
    local high = Compat.Read("number", 1, name, index, have + STEP)
    if not (low and high) then return nil, why end
    return (high - low) / STEP
end

-- A function that answers for all of an attribute you have: what one point of it is worth.
local function share(key, unit, name)
    local all, why = Compat.Read("number", 1, name)
    local have = ctx.attributes[key]
    if not (all and have and have > 0) then return nil, why end
    return all * unit / have
end

local function readShares()
    for name, keys in pairs(BY_STAT) do
        for _, key in ipairs(keys) do keep(ctx.perPoint[name], key, slope(name, key)) end
    end
    local F = ctx.formulas
    keep(ctx, "dodgePerAgility", share("agility", F and F.DODGE_UNIT or 1, "GetDodgeChanceFromAttribute"))
    if not F then return end
    keep(ctx, "manaPerSpirit", share("spirit", 5, "GetManaRegenFromSpirit"))             -- a second's worth, times 5
    keep(ctx, "healthPerSpirit", share("spirit", 5 * F.STANDING, "GetHealthRegenFromSpirit"))
end

-- ── Who you are ───────────────────────────────────────────────────────────────────────────────

local function readSpecialization()
    if ctx.formulas then
        ctx.tree, ctx.role = Compat.TalentTree(), Compat.PlayedRole()
        return
    end
    local index = Compat.Read("number", 1, "C_SpecializationInfo.GetSpecialization")
    if not index then return end
    local sex = Compat.Read("number", 1, "UnitSex", "player")
    local got = "C_SpecializationInfo.GetSpecializationInfo"
    ctx.spec = Compat.Read("number", 1, got, index, false, false, nil, sex)
    ctx.role = Compat.Read("string", 5, got, index, false, false, nil, sex)
    ctx.primary = Compat.Read("number", 6, got, index, false, false, nil, sex)
end

local FURY = 72                          -- the specialization that has Titan's Grip (spell 46917)

local function readHands()
    ctx.dualWield = Compat.Read("boolean", 1, "CanDualWield")
    ctx.titansGrip = ctx.spec == FURY
end

-- Your ranks of one row: a talent's points, or the one rank of your race's own trait.
local function rankOf(row, ranks)
    if row.race then return row.race == ctx.race and 1 or nil end
    return row.class == ctx.class and ranks[row.spell] or nil
end

-- The walk over the whole tree is most of what reading your character costs, and new gear changes no talent. What is
-- read while the game is still changing is read again, and so is an empty tree, which may not have loaded.
local function talentRanks()
    if not ctx.formulas then return {} end
    if retold or not told or not next(told) then told = Compat.TalentRanks() end
    if not settling then retold = false end
    return told or {}
end

-- The talent and racial rows that are yours. Answers them as text for the signature.
local function readTalents()
    local raises, turns, said = {}, {}, {}
    local ranks = talentRanks()
    for _, row in ipairs(ctx.formulas and NS.Talents_Forever.ROWS or {}) do
        local rank = rankOf(row, ranks)
        local percent = rank and row.ranks[math.min(rank, #row.ranks)]
        if percent then
            said[#said + 1] = row.spell .. "=" .. rank
            if row.raises then
                raises[row.raises] = (raises[row.raises] or 1) * (1 + percent / 100)
            else
                turns[#turns + 1] = { row = row, percent = percent }
            end
        end
    end
    ctx.talents = { raises = raises, turns = turns }
    return table.concat(said, ",")
end

local function readGear()
    local said = {}
    for slot = FIRST_SLOT, LAST_SLOT do
        local link, why = Compat.WornLink(slot)
        if why ~= "secret" then ctx.worn[slot] = link end
        said[slot] = ctx.worn[slot] or ""
    end
    ctx.skills = {}
    for _, slot in ipairs(WEAPON_SLOTS) do
        local skill = Context.SkillOf(ctx.worn[slot])
        if skill then ctx.skills[skill] = true end
    end
    return table.concat(said, "\n")
end

--- The weapon skill input a weapon uses, from its link or its class and subclass; nil for anything else and
--- on a client without weapon skills.
function Context.SkillOf(link, classID, subClassID)
    local F = ctx.formulas
    if not F then return nil end
    if link then classID, subClassID = Compat.WeaponKind(link) end
    return classID == F.WEAPON_CLASS and F.SKILL_OF[subClassID] or nil
end

--- The one weapon skill in `stats` that counts: points in a skill help weapons of that kind alone, so with two kinds
--- in hand the larger amount is the gain and never the sum. `item`'s own kind counts beside the ones you wear.
--- @return string|nil key the skill's input key
function Context.BestSkill(stats, who, item)
    local own = item and Context.SkillOf(nil, item.classID, item.subClassID)
    local best
    for key, amount in pairs(stats) do
        if who.skills[key] or (own and own == key) then
            local most = best and stats[best]
            if not best or amount > most or (amount == most and key < best) then best = key end
        end
    end
    return best
end

local function sign()
    local partial, unsettled = ctx.partial and "partial" or "", settling and "settling" or ""
    local n = #parts
    if signature and not changed and parts[n - 1] == partial and parts[n] == unsettled then return end
    parts[n - 1], parts[n] = partial, unsettled
    signature = table.concat(parts, "|")
end

local function readWho()
    if Compat.InCombatLockdown() then settling = true end                -- what is read now is read again after it
    ctx.formulas = Compat.ForClient(FOREVER) and NS.Formulas_Forever or nil
    ctx.class = Compat.Read("string", 2, "UnitClass", "player") or ctx.class
    ctx.race = Compat.Read("string", 2, "UnitRace", "player") or ctx.race
    ctx.level = Compat.Read("number", 1, "UnitLevel", "player") or ctx.level
    readSpecialization()
    local part = ctx.spec or ctx.tree
    ctx.build = part and tostring(ctx.class) .. ":" .. part or tostring(ctx.class)
    readHands()
    local talents, gear = readTalents(), readGear()
    parts = { tostring(ctx.class), tostring(ctx.level), tostring(ctx.build), tostring(ctx.role), tostring(ctx.dualWield), talents, gear, "", "" }
end

-- For the debug log, and written there only when it changes.
local function tell()
    NS.DebugChanged("char", "Char", "read %s, level %s: %s", ctx.build, ctx.level,
        ctx.partial and "some of it could not be read yet" or "all of it could be read")
end

-- Who you are is read again only when that changed: the talent walk is far dearer than the numbers.
local function refresh()
    ctx.partial = Compat.InCombatLockdown() and ctx.partial or nil      -- a fight cannot fill a hole for good
    if changed then readWho() end
    readNumbers()
    readShares()
    sign()
    stale, changed = false, false
    tell()
end

function Context.Get()
    if NS.IsStoodDown() then Context.Invalidate() end
    if stale or changed then refresh() end
    return ctx
end

function Context.Signature()
    -- A context with holes in it is worth another look as soon as any value moves.
    if changed or (stale and ctx.partial) then refresh() end
    return signature
end

function Context.Invalidate() stale, changed, retold = true, true, true end

-- ── The game's events ─────────────────────────────────────────────────────────────────────────
-- They only mark: a mark costs nothing, and the next new item reads the numbers once.

function NS.addon:OnCharacterChanged(event, unit)
    if event == "PLAYER_SPECIALIZATION_CHANGED" and not Context.MayBeYou(unit) then return end
    stale, changed, settling = true, true, true
    if event ~= "PLAYER_EQUIPMENT_CHANGED" then retold = true end
end

-- A trainer teaches you to dual wield and nothing else about you changes. The event comes for every spell, so one answer
-- is compared and the rest left alone.
function NS.addon:OnSpellsChanged()
    if changed or Compat.Read("boolean", 1, "CanDualWield") == ctx.dualWield then return end
    stale, changed = true, true
end

-- UNIT_STATS comes for anyone near you. A unit the game hides may be you.
function Context.MayBeYou(unit) return Compat.IsSecret(unit) or unit == nil or unit == "player" end

function NS.addon:OnCharacterValues(_, unit)
    if not Context.MayBeYou(unit) then return end
    stale = true
    if settling and not Compat.InCombatLockdown() then settling, changed = false, true end
end

for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "PLAYER_LEVEL_CHANGED",
                         "PLAYER_TALENT_UPDATE", "PLAYER_SPECIALIZATION_CHANGED", "TRAIT_CONFIG_UPDATED",
                         "ACTIVE_COMBAT_CONFIG_CHANGED", "PLAYER_ROLES_ASSIGNED" }) do
    NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { event, "OnCharacterChanged" }
end
for _, event in ipairs({ "UNIT_STATS", "COMBAT_RATING_UPDATE", "MASTERY_UPDATE", "PLAYER_REGEN_ENABLED" }) do
    NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { event, "OnCharacterValues" }
end
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "SPELLS_CHANGED", "OnSpellsChanged" }
-- Nothing was heard while the addon stood down.
NS.STAND_UP[#NS.STAND_UP + 1] = Context.Invalidate
