local _, NS = ...
-- modules/ProbeSections.lua — what `/rtm probe` reads (modules/Probe.lua runs, saves and explains it).
-- Every read goes through P.Answer, P.Kind or P.Plain, so a function this client lacks is recorded as
-- "absent", one that raises as its error, and a secret as the word.
--
-- LOAD-BEARING POSITION: after modules/Probe.lua, whose NS.Probe it adds to at FILE SCOPE.

local P = NS.Probe
local Compat = NS.Compat

-- ── The function reads ─────────────────────────────────────────────────────────────────────────

local STATS = 5                                   -- Strength, Agility, Stamina, Intellect, Spirit
local STAT_VALUES = { 1, 20, 21, 100 }
local RATINGS = 32                                -- every CR_* index the interface code names, and the gaps
local RATING_VALUES = { 1, 8, 10, 14, 16, 28 }
local SCHOOLS = 7                                 -- physical, then the six magic schools

local BY_STAT = { "GetAttackPowerForStat", "GetRangedAttackPowerForStat", "GetCritChanceFromStat",
                  "GetSpellCritChanceFromStat" }

local PLAYER_READS = { "UnitArmor", "UnitHealthMax", "UnitAttackPower", "UnitRangedAttackPower", "UnitDamage",
                       "UnitAttackSpeed", "UnitRangedDamage", "UnitSpellHaste", "UnitDefenseSkill" }

local PLAIN_READS = { "GetCritChance", "GetRangedCritChance", "GetSpellCritChance", "GetSpellBonusHealing",
                      "GetHitModifier", "GetOffhandHitModifier", "GetRangedHitModifier", "GetSpellHitModifier",
                      "GetHaste", "GetMeleeHaste", "GetRangedHaste", "GetExpertise", "GetDodgeChance",
                      "GetParryChance", "GetBlockChance", "GetShieldBlock", "GetManaRegen", "GetHealthRegen",
                      "GetMasteryEffect", "GetLifesteal", "GetAvoidance", "GetSpeed", "GetSpellPenetration",
                      "GetArmorPenetration", "GetOverrideAPBySpellPower", "GetPowerRegen" }

--- The conversion functions of the design: { name, args... } each.
function P.ConversionReads()
    local out = {}
    for index = 1, RATINGS do
        for _, value in ipairs(RATING_VALUES) do
            out[#out + 1] = { "GetCombatRatingBonusForCombatRatingValue", index, value }
        end
    end
    for _, name in ipairs(BY_STAT) do
        for stat = 1, STATS do
            for _, value in ipairs(STAT_VALUES) do out[#out + 1] = { name, stat, value } end
            local current = P.Plain("UnitStat", 2, "player", stat)
            if type(current) == "number" then out[#out + 1] = { name, stat, current } end
        end
    end
    out[#out + 1] = { "UnitHPPerStamina", "player" }
    out[#out + 1] = { "GetDodgeChanceFromAttribute" }
    out[#out + 1] = { "GetManaRegenFromSpirit" }
    out[#out + 1] = { "GetHealthRegenFromSpirit" }
    return out
end

--- What the character sheet reads.
function P.SheetReads()
    local out = {}
    for stat = 1, STATS do out[#out + 1] = { "UnitStat", "player", stat } end
    for _, name in ipairs(PLAYER_READS) do out[#out + 1] = { name, "player" } end
    out[#out + 1] = { "UnitPowerMax", "player", 0 }
    for _, name in ipairs(PLAIN_READS) do out[#out + 1] = { name } end
    for school = 1, SCHOOLS do
        out[#out + 1] = { "GetSpellBonusDamage", school }
        out[#out + 1] = { "GetSpellCritChance", school }
    end
    for school = 0, SCHOOLS - 1 do out[#out + 1] = { "UnitResistance", "player", school } end
    for index = 1, RATINGS do
        out[#out + 1] = { "GetCombatRating", index }
        out[#out + 1] = { "GetCombatRatingBonus", index }
    end
    for _, index in ipairs({ 29, 31 }) do out[#out + 1] = { "GetVersatilityBonus", index } end
    return out
end

local function label(read)
    local args = {}
    for i = 2, #read do args[i - 1] = tostring(read[i]) end
    return read[1] .. "(" .. table.concat(args, ", ") .. ")"
end

-- Runs `answer` (P.Answer or P.Kind) over a list of reads: "Name(args)" -> answer, and one plain
-- "Name" -> "absent" for a function this client lacks.
local function each(reads, answer)
    local out = {}
    for _, read in ipairs(reads) do
        local got = answer(unpack(read))
        if got == "absent" then out[read[1]] = got else out[label(read)] = got end
    end
    return out
end

-- ── The character ──────────────────────────────────────────────────────────────────────────────

local ADDONS = { "Pawn", "RatingBuster", "LootHistory", "SearchMaster", "BetterWho" }

local function character()
    local loaded = {}
    for _, name in ipairs(ADDONS) do loaded[name] = P.Answer("C_AddOns.IsAddOnLoaded", name) end
    return {
        class = P.Answer("UnitClass", "player"),
        race = P.Answer("UnitRace", "player"),
        level = P.Answer("UnitLevel", "player"),
        instance = P.Answer("IsInInstance"),
        addons = loaded,
    }
end

-- ── Talents: the active configuration's tree, and every talent in it with its spell ────────────

local function configID()
    local id = P.Plain("C_ClassTalents.GetActiveConfigID", 1)
    if id then return id end
    local group = P.Plain("C_SpecializationInfo.GetActiveSpecGroup", 1)
    return group and P.Plain("C_SpecializationInfo.GetCombatConfigIDForSpecGroup", 1, group)
end

local function field(t, key)
    if type(t) ~= "table" then return nil end
    local v = t[key]
    if Compat.IsSecret(v) then return nil end
    return v
end

local function talentSpell(config, entryID)
    local entry = P.Plain("C_Traits.GetEntryInfo", 1, config, entryID)
    local definition = field(entry, "definitionID")
    local info = definition and P.Plain("C_Traits.GetDefinitionInfo", 1, definition)
    local spell = field(info, "spellID")
    return { entry = entryID, spell = spell, name = spell and P.Answer("C_Spell.GetSpellName", spell) or nil,
             maxRanks = field(entry, "maxRanks") }
end

local function talent(config, nodeID)
    local info = P.Plain("C_Traits.GetNodeInfo", 1, config, nodeID)
    if type(info) ~= "table" or field(info, "ID") == 0 then return nil end
    local row = { node = nodeID, ranks = P.Clean(info.activeRank), bought = P.Clean(info.ranksPurchased),
                  groups = P.Clean(info.groupIDs, 1), active = P.Clean(info.activeEntry, 1), entries = {} }
    for i, entryID in ipairs(field(info, "entryIDs") or {}) do row.entries[i] = talentSpell(config, entryID) end
    return row
end

local function groupIDs(tree)
    local ids = {}
    for _, display in ipairs(P.Plain("C_Traits.GetGroupDisplayInfoByTreeID", 1, tree) or {}) do
        ids[#ids + 1] = field(display, "groupID")
    end
    return ids
end

-- The specialization, asked of the global and of the namespace: a client may have either.
local function specialization()
    local out = {}
    for _, space in ipairs({ "", "C_SpecializationInfo." }) do
        out[space .. "GetSpecialization"] = P.Answer(space .. "GetSpecialization")
        local index = P.Plain(space .. "GetSpecialization", 1)
        if index then
            out[space .. "GetSpecializationInfo"] = P.Answer(space .. "GetSpecializationInfo", index)
        end
    end
    return out
end

local function talents()
    local out = { spec = specialization(), trees = {} }
    local config = configID()
    out.config = P.Clean(config)
    if not config then return out end
    for _, tree in ipairs(field(P.Plain("C_Traits.GetConfigInfo", 1, config), "treeIDs") or {}) do
        local row = { tree = tree, groups = P.Answer("C_Traits.GetGroupDisplayInfoByTreeID", tree), talents = {} }
        local ids = groupIDs(tree)
        if #ids > 0 then row.spent = P.Answer("C_Traits.GetGroupCurrencyInfo", config, ids) end
        for _, node in ipairs(P.Plain("C_Traits.GetTreeNodes", 1, tree) or {}) do
            row.talents[#row.talents + 1] = talent(config, node)
        end
        out.trees[#out.trees + 1] = row
    end
    return out
end

-- ── Items ──────────────────────────────────────────────────────────────────────────────────────

local FIRST_SLOT, LAST_SLOT = 0, 19      -- ammunition to tabard
local BAGS = 5
local MOST_SPARES = 8

-- The link with its enchant and four gem fields emptied, or nil when it holds none.
local function bareLink(link)
    local bare = link:gsub("(item:%d+):[^:|]*:[^:|]*:[^:|]*:[^:|]*:[^:|]*:", "%1::::::", 1)
    if bare ~= link then return bare end
    return nil
end

local function item(link, tooltip, ...)
    local out = {
        link = link,
        info = P.Answer("C_Item.GetItemInfo", link),
        stats = P.Answer("C_Item.GetItemStats", link),
        tooltip = P.Answer(tooltip, ...),
    }
    local bare = bareLink(link)
    if bare then
        out.bare = { link = bare, stats = P.Answer("C_Item.GetItemStats", bare),
                     tooltip = P.Answer("C_TooltipInfo.GetHyperlink", bare) }
    end
    return out
end

local function wornLink(slot)
    local link = P.Plain("GetInventoryItemLink", 1, "player", slot)
    return type(link) == "string" and link or nil
end

local NO_GUID = { ["nil"] = true, secret = true, unreadable = true }   -- what is saved in place of one

--- Whether the item with this saved GUID is one the player wears: "unknown" when the client did not name
--- it, or names no worn item, so a check that asks never refuses the owner for want of an answer.
function P.IsWorn(guid)
    if NO_GUID[guid] then return "unknown" end
    local answer = "unknown"
    for slot = FIRST_SLOT, LAST_SLOT do
        local worn = field(P.Plain("C_TooltipInfo.GetInventoryItem", 1, "player", slot), "guid")
        if worn ~= nil and worn == guid then return true end
        if worn ~= nil then answer = false end
    end
    return answer
end

local function wornItems()
    local out = {}
    for slot = FIRST_SLOT, LAST_SLOT do
        local link = wornLink(slot)
        if link then
            local row = item(link, "C_TooltipInfo.GetInventoryItem", "player", slot)
            row.slot = slot
            out[#out + 1] = row
        end
    end
    return out
end

-- ── The game's own comparison ──────────────────────────────────────────────────────────────────

-- Up to MOST_SPARES wearable items out of the bags, one per kind of slot.
local function spares()
    local out, seen = {}, { [""] = true, INVTYPE_NON_EQUIP = true, INVTYPE_NON_EQUIP_IGNORE = true,
                            INVTYPE_BAG = true, INVTYPE_QUIVER = true, INVTYPE_AMMO = true }
    for bag = 0, BAGS do
        for slot = 1, P.Plain("C_Container.GetContainerNumSlots", 1, bag) or 0 do
            local link = P.Plain("C_Container.GetContainerItemLink", 1, bag, slot)
            local kind = type(link) == "string" and P.Plain("C_Item.GetItemInfoInstant", 4, link)
            if kind and not seen[kind] and #out < MOST_SPARES then
                seen[kind] = true
                out[#out + 1] = { link = link, bag = bag, slot = slot }
            end
        end
    end
    return out
end

-- GetItemComparisonDelta as Blizzard's TooltipComparisonManager asks it: methods 2 and 3 pair the new
-- item with one from the bags, any method but 0 (a single item) passes the second item.
local function delta(new, info)
    local method, against = field(info, "method"), field(info, "item")
    if not against then return "no item to compare with" end
    local second = method ~= 0 and field(field(info, "additionalItems"), 1) or nil
    return P.Answer("C_TooltipComparison.GetItemComparisonDelta", new, against, second, method == 2 or method == 3)
end

-- Method 0 compares one to one with each worn item (two rings, two trinkets, two one-handers), and the
-- game writes a comparison under every one of them, so the ones after the first are asked too.
local function moreDeltas(new, info)
    local out = {}
    if field(info, "method") ~= 0 then return out end
    for i, against in ipairs(field(info, "additionalItems") or {}) do
        out[i] = P.Answer("C_TooltipComparison.GetItemComparisonDelta", new, against, nil, false)
    end
    return out
end

local function compareOne(new)
    local info = P.Plain("C_TooltipComparison.GetItemComparisonInfo", 1, new)
    return { info = P.Answer("C_TooltipComparison.GetItemComparisonInfo", new),
             delta = delta(new, info), more = moreDeltas(new, info) }
end

local function compare()
    local out = { items = {} }
    for _, spare in ipairs(spares()) do
        local row = item(spare.link, "C_TooltipInfo.GetBagItem", spare.bag, spare.slot)
        row.byLink = compareOne({ hyperlink = spare.link })
        local guid = field(P.Plain("C_TooltipInfo.GetBagItem", 1, spare.bag, spare.slot), "guid")
        if guid then row.byGUID = compareOne({ guid = guid }) end
        out.items[#out.items + 1] = row
    end
    if #out.items == 0 then out.note = "no wearable item in the bags" end
    return out
end

-- ── The client's own strings, constants and interface parts ────────────────────────────────────

local STRING_PREFIXES = { "ITEM_MOD_", "ITEM_SPELL_TRIGGER_", "ITEM_SET_", "ITEM_RESIST_", "ITEM_SOCKET_", "ITEM_DELTA_",
                          "ITEM_COMPARISON_", "EMPTY_SOCKET_", "RESISTANCE", "DAMAGE_TEMPLATE", "DPS_TEMPLATE",
                          "ARMOR_TEMPLATE", "SHIELD_BLOCK_TEMPLATE", "SINGLE_DAMAGE_TEMPLATE",
                          "PLUS_DAMAGE_TEMPLATE", "ITEM_LIMIT_CATEGORY", "ITEM_UNIQUE" }

-- Strings the design leans on by name, recorded even where the client has none.
local STRINGS = { "ITEM_MOD_STRENGTH", "ITEM_MOD_AGILITY", "ITEM_MOD_STAMINA", "ITEM_MOD_INTELLECT",
                  "ITEM_MOD_SPIRIT", "ITEM_MOD_STRENGTH_SHORT", "ITEM_MOD_AGILITY_SHORT",
                  "ITEM_MOD_STAMINA_SHORT", "ITEM_MOD_INTELLECT_SHORT", "ITEM_MOD_SPIRIT_SHORT",
                  "ITEM_MOD_ATTACK_POWER_SHORT", "ITEM_MOD_RANGED_ATTACK_POWER_SHORT", "ITEM_MOD_HIT_RATING_SHORT",
                  "ITEM_MOD_HIT_SPELL_RATING_SHORT", "ITEM_MOD_CRIT_RATING_SHORT",
                  "ITEM_MOD_CRIT_SPELL_RATING_SHORT", "ITEM_MOD_HASTE_RATING_SHORT",
                  "ITEM_MOD_SPELL_POWER_SHORT", "ITEM_MOD_SPELL_DAMAGE_DONE_SHORT",
                  "ITEM_MOD_SPELL_HEALING_DONE_SHORT", "ITEM_MOD_MANA_REGENERATION_SHORT",
                  "ITEM_MOD_DEFENSE_SKILL_RATING_SHORT", "ITEM_MOD_BLOCK_VALUE_SHORT",
                  "ITEM_MOD_MASTERY_RATING_SHORT", "ITEM_MOD_VERSATILITY", "ITEM_SPELL_TRIGGER_ONUSE",
                  "ITEM_SPELL_TRIGGER_ONEQUIP", "ITEM_SPELL_TRIGGER_ONPROC", "ITEM_DELTA_DESCRIPTION" }

local function strings()
    local out = {}
    for _, name in ipairs(STRINGS) do out[name] = "absent" end
    for _, list in ipairs({ STRINGS, Compat.GlobalNames(STRING_PREFIXES) }) do
        for _, name in ipairs(list) do
            local text = Compat.Resolve(name)
            if Compat.IsSecret(text) or type(text) == "string" then out[name] = P.Clean(text) end
        end
    end
    return out
end

local CONSTANTS = { "INTELLECT_BREAK", "MANA_PER_INTELLECT", "STAMINA_BREAK", "ATTACK_POWER_MAGIC_NUMBER" }

local function constants()
    local out = {}
    for _, name in ipairs(CONSTANTS) do
        local v = Compat.Resolve(name)
        out[name] = v == nil and "absent" or P.Clean(v)
    end
    for _, name in ipairs(Compat.GlobalNames({ "CR_" })) do
        local v = Compat.Resolve(name)
        if not Compat.IsSecret(v) and type(v) == "number" then out[name] = v end
    end
    return out
end

local PARTS = { "GameTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ItemRefTooltip", "TooltipComparisonManager",
                "TooltipComparisonManager.SetItemTooltip", "TooltipDataProcessor.AddTooltipPostCall",
                "TooltipDataProcessor.AddLinePostCall", "TooltipUtil.GetDisplayedItem", "hooksecurefunc",
                "GetItemStats", "C_Item.GetItemStatDelta", "issecretvalue", "C_Secrets.ShouldUnitStatsBeSecret" }

local function parts()
    local out = { alwaysCompareItems = P.Answer("GetCVar", "alwaysCompareItems"),
                  allowCompareWithToggle = P.Answer("GetCVar", "allowCompareWithToggle") }
    for _, name in ipairs(PARTS) do out[name] = type(Compat.Resolve(name)) end
    return out
end

-- ── The list `/rtm probe` runs ─────────────────────────────────────────────────────────────────

P.SECTIONS = {
    { "character", character },
    { "talents",   talents },
    { "functions", function() return each(P.ConversionReads(), P.Answer) end },
    { "sheet",     function() return each(P.SheetReads(), P.Answer) end },
    { "items",     wornItems },
    { "compare",   compare },
    { "strings",   strings },
    { "constants", constants },
    { "parts",     parts },
}

local function count(t)
    local n = 0
    for _ in pairs(type(t) == "table" and t or {}) do n = n + 1 end
    return n
end

local function absentNames(record)
    local out = {}
    for _, section in ipairs({ "functions", "sheet" }) do
        for name, answer in pairs(record[section]) do
            if answer == "absent" then out[#out + 1] = name end
        end
    end
    table.sort(out)
    return out
end

--- The short read-out for the debug console; the record itself is in the saved file.
--- @return table lines
function P.Summary(record)
    local absent = absentNames(record)
    local out = { ("client=%s addon=%s"):format(record.client, record.addon) }
    for _, section in ipairs(P.SECTIONS) do
        local answer = record[section[1]]
        out[#out + 1] = answer.error and ("%s: failed: %s"):format(section[1], tostring(answer.error))
            or ("%s: %d entries"):format(section[1], count(answer.items or answer.trees or answer))
    end
    out[#out + 1] = "not on this client: " .. (#absent > 0 and table.concat(absent, ", ") or "none")
    return out
end

-- ── The list `/rtm probe combat` runs ──────────────────────────────────────────────────────────

local COMBAT_ITEMS = 3           -- worn items read in a fight
local RESTRICTIONS = 6           -- Enum.AddOnRestrictionType, 0 to 5

-- How a tooltip's lines read: how many, and how many hold something secret.
local function lineKinds(slot)
    local data = P.Plain("C_TooltipInfo.GetInventoryItem", 1, "player", slot)
    local lines = field(data, "lines")
    if type(lines) ~= "table" then return "unreadable" end
    local out = { lines = 0, secret = 0 }
    for _, line in ipairs(lines) do
        out.lines = out.lines + 1
        if P.KindOf(line) ~= "plain" then out.secret = out.secret + 1 end
    end
    return out
end

-- One part of the combat read: its answer, or its error, so a part that raises never loses the others.
local function part(fn, ...)
    local ok, answer = pcall(fn, ...)
    if ok then return answer end
    return { error = P.Clean(answer) }
end

local function itemKinds()
    local out = {}
    for slot = 1, LAST_SLOT do
        local link = wornLink(slot)
        if link and #out < COMBAT_ITEMS then
            out[#out + 1] = { slot = slot, stats = P.Kind("C_Item.GetItemStats", link),
                              tooltip = P.Kind("C_TooltipInfo.GetInventoryItem", "player", slot),
                              lines = part(lineKinds, slot) }
        end
    end
    return out
end

-- The open tooltip's own answers: its size and its second line.
local function openTooltip()
    local out = {}
    for _, row in ipairs({ { "GameTooltip", "IsShown" }, { "GameTooltip", "GetWidth" }, { "GameTooltip", "NumLines" },
                           { "GameTooltipTextLeft2", "GetText" } }) do
        local frame = Compat.Resolve(row[1])
        local method = type(frame) == "table" and frame[row[2]]
        if type(method) == "function" then
            local ok, v = pcall(method, frame)
            out[row[1] .. ":" .. row[2]] = ok and P.KindOf(v) or "error"
        else
            out[row[1] .. ":" .. row[2]] = "absent"
        end
    end
    return out
end

local function restrictions()
    local out = {}
    for kind = 0, RESTRICTIONS - 1 do
        out[kind] = P.Answer("C_RestrictedActions.GetAddOnRestrictionState", kind)
    end
    return out
end

--- What kind each answer is right now, with no value kept.
function P.CombatKinds()
    return {
        restrictions = part(restrictions),
        statsSecret = P.Answer("C_Secrets.ShouldUnitStatsBeSecret"),
        functions = part(function() return each(P.ConversionReads(), P.Kind) end),
        sheet = part(function() return each(P.SheetReads(), P.Kind) end),
        items = part(itemKinds),
        tooltip = part(openTooltip),
    }
end
