-- tests/character.lua — a made-up character for the suites that turn stats into results: an addon on a named
-- client whose stat functions answer simple sums. Returns character(client, who) -> NS, mock, who. A case
-- changes `who` and fires the event the game would.
--
-- The rating figures are WoW Forever's own, read by /rtm probe on 2026-12-30 and the same at levels 1, 12, 22 and
-- 60: 16 spell hit rating is 1.6%, 28 spell crit rating is 2%. Everything else is made up to make the sums easy
-- to read.
local T = _G.RTM_TEST
local Client = dofile("tests/_kit/mock_client.lua")

local PER_PERCENT = { [3] = 12, [4] = 15, [5] = 5, [6] = 10, [7] = 10, [8] = 10, [9] = 14, [10] = 14, [11] = 14,
                      [18] = 10, [20] = 10, [24] = 10 }

local function defaults(who)
    who.class = who.class or "MAGE"
    who.level = who.level or 60
    who.stats = who.stats or { 40, 50, 100, 200, 120 }           -- Strength, Agility, Stamina, Intellect, Spirit
    who.ratings = who.ratings or {}
    who.links = who.links or {}
    who.weapons = who.weapons or {}
    who.talents = who.talents or {}                              -- { [spell] = ranks }
    who.hide = who.hide or function(value) return value end      -- a fight that hides values puts T.secret here
    return who
end

local function install(m, who)
    m._G = setmetatable({}, { __index = function(_, k)
        local v = rawget(m, k)
        if v ~= nil then return v end
        return _G[k]
    end, __newindex = function(_, k, v) _G[k] = v end })
    m.InCombatLockdown = function() return who.fighting == true end
    m.UnitClass = function() return who.class, who.class end
    m.UnitRace = function() return who.race or "Orc", who.race or "Orc", 2 end
    m.UnitLevel = function() return who.level end
    m.UnitStat = function(_, index) return who.hide(who.stats[index]), who.hide(who.stats[index]) end
    m.UnitHPPerStamina = function() return 10 end
    m.GetCombatRating = function(index) return who.hide(who.ratings[index] or 0) end
    m.GetCombatRatingBonusForCombatRatingValue = function(index, value)
        if who.curve then return who.curve(value) end
        return value / (PER_PERCENT[index] or 10)
    end
    m.GetAttackPowerForStat = function(index, value) return who.hide((index == 1 and 2 or 1) * value) end
    m.GetRangedAttackPowerForStat = function(index, value) return who.hide(index == 2 and 2 * value or 0) end
    m.GetCritChanceFromStat = function(_, value) return who.hide(value / 2000) end
    m.GetSpellCritChanceFromStat = function(_, value) return who.hide(value / 6000) end
    m.GetDodgeChanceFromAttribute = function() return who.hide(who.stats[2] / 2000) end
    m.GetManaRegenFromSpirit = function() return who.stats[5] / 20, 0 end
    m.GetHealthRegenFromSpirit = function() return who.stats[5] / 10 end
    m.GetInventoryItemLink = function(_, slot) return who.links[slot] end
    m.C_Item = { GetItemInfoInstant = function(link)
        return 1, "", "", "", 1, who.weapons[link] and 2 or 4, who.weapons[link] or 1
    end }
    m.CanDualWield = function() return who.dualWield == true end
    m.C_ClassTalents = { GetActiveConfigID = function() return 7 end }
    m.C_Traits = {
        GetConfigInfo = function() return { treeIDs = { 70 } } end,
        GetTreeNodes = function()
            local out = {}
            for spell in pairs(who.talents) do out[#out + 1] = spell end
            return out
        end,
        GetNodeInfo = function(_, node) return { ID = node, activeRank = who.talents[node], entryIDs = { node } } end,
        GetEntryInfo = function(_, entry) return { definitionID = entry } end,
        GetDefinitionInfo = function(definition) return { spellID = definition } end,
    }
    m.C_SpecializationInfo = {
        GetSpecialization = function() return who.spec and 1 or nil end,
        GetSpecializationInfo = function() return who.spec, "", "", 1, who.role, who.primary end,
    }
    m.GetMasteryEffect = function() return 10, who.mastery end
    m.GetUnitMaxHealthModifier = function() return who.healthFactor or 1 end
end

return function(client, who)
    who = defaults(who or {})
    local ns, m = T.enableAddon{ mock = function(m)
        install(m, who)
        if who.change then who.change(m) end
    end }
    Client.apply(m, client)              -- after the load, which puts this run's own profile on
    ns.Context.Invalidate()
    return ns, m, who
end
