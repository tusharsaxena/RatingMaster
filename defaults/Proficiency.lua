local _, NS = ...
-- defaults/Proficiency.lua — which class can ever use which kind of armor and weapon, per client. Data only, read
-- at CALL time by modules/Comparer.lua: an item your class can never use gets no comparison (spec §5).
--
-- Source: the game's own SkillRaceClassInfo table, as published by wago.tools and read 2026-12-30:
--   WoW Forever  https://wago.tools/db2/SkillRaceClassInfo?build=1.60.1.71619
--   Retail       https://wago.tools/db2/SkillRaceClassInfo?build=12.1.7.71586
-- A class is listed when it can learn the skill at all, at any level and from any trainer or talent: "never" is
-- the question, not "not yet". A kind that is not listed here is left alone, so a kind this table does not know is
-- compared and not hidden.
--
--   weapon, armor   [subclass] = { CLASS = true }: Enum.ItemWeaponSubclass, Enum.ItemArmorSubclass
--   offhand         who can hold a weapon that only goes in the off hand; absent where it is not asked

local function set(text)
    local out = {}
    for class in text:gmatch("%u+") do out[class] = true end
    return out
end

NS.Proficiency = {
    forever = {
        weapon = {
            [0] = set("WARRIOR PALADIN HUNTER ROGUE SHAMAN"),                     -- axes
            [1] = set("WARRIOR PALADIN HUNTER SHAMAN"),                           -- two-handed axes
            [2] = set("WARRIOR HUNTER ROGUE"),                                    -- bows
            [3] = set("WARRIOR HUNTER ROGUE"),                                    -- guns
            [4] = set("WARRIOR PALADIN ROGUE PRIEST SHAMAN DRUID"),               -- maces
            [5] = set("WARRIOR PALADIN SHAMAN DRUID"),                            -- two-handed maces
            [6] = set("WARRIOR PALADIN HUNTER DRUID"),                            -- polearms
            [7] = set("WARRIOR PALADIN HUNTER ROGUE MAGE WARLOCK"),               -- swords
            [8] = set("WARRIOR PALADIN HUNTER"),                                  -- two-handed swords
            [10] = set("WARRIOR HUNTER PRIEST SHAMAN MAGE WARLOCK DRUID"),        -- staves
            [13] = set("WARRIOR HUNTER ROGUE SHAMAN DRUID"),                      -- fist weapons
            [15] = set("WARRIOR HUNTER ROGUE PRIEST SHAMAN MAGE WARLOCK DRUID"),  -- daggers
            [16] = set("WARRIOR HUNTER ROGUE"),                                   -- thrown
            [18] = set("WARRIOR HUNTER ROGUE"),                                   -- crossbows
            [19] = set("PRIEST MAGE WARLOCK"),                                    -- wands
        },
        armor = {
            [2] = set("WARRIOR PALADIN HUNTER ROGUE SHAMAN DRUID"),               -- leather
            [3] = set("WARRIOR PALADIN HUNTER SHAMAN"),                           -- mail
            [4] = set("WARRIOR PALADIN"),                                         -- plate
            [6] = set("WARRIOR PALADIN SHAMAN"),                                  -- shields
            -- No skill of their own; each is made for one class.
            [7] = set("PALADIN"), [8] = set("DRUID"), [9] = set("SHAMAN"),        -- librams, idols, totems
        },
        offhand = set("WARRIOR HUNTER ROGUE SHAMAN"),                             -- skill 118, Dual Wield
    },
    retail = {
        weapon = {
            [0] = set("WARRIOR PALADIN HUNTER ROGUE DEATHKNIGHT SHAMAN MONK DEMONHUNTER EVOKER"),
            [1] = set("WARRIOR PALADIN HUNTER DEATHKNIGHT SHAMAN EVOKER"),
            [2] = set("WARRIOR HUNTER ROGUE"),
            [3] = set("WARRIOR HUNTER ROGUE"),
            [4] = set("WARRIOR PALADIN ROGUE PRIEST DEATHKNIGHT SHAMAN MONK DRUID EVOKER"),
            [5] = set("WARRIOR PALADIN DEATHKNIGHT SHAMAN DRUID EVOKER"),
            [6] = set("WARRIOR PALADIN HUNTER DEATHKNIGHT MONK DRUID"),
            [7] = set("WARRIOR PALADIN HUNTER ROGUE DEATHKNIGHT MAGE WARLOCK MONK DEMONHUNTER EVOKER"),
            [8] = set("WARRIOR PALADIN HUNTER DEATHKNIGHT EVOKER"),
            [9] = set("DEMONHUNTER"),                                             -- warglaives
            [10] = set("WARRIOR HUNTER PRIEST SHAMAN MAGE WARLOCK MONK DRUID EVOKER"),
            [13] = set("WARRIOR HUNTER ROGUE SHAMAN MONK DRUID DEMONHUNTER EVOKER"),
            [15] = set("WARRIOR HUNTER ROGUE PRIEST SHAMAN MAGE WARLOCK DRUID DEMONHUNTER EVOKER"),
            [18] = set("WARRIOR HUNTER ROGUE"),
            [19] = set("PRIEST MAGE WARLOCK"),
        },
        armor = {
            [2] = set("WARRIOR PALADIN HUNTER ROGUE DEATHKNIGHT SHAMAN MONK DRUID DEMONHUNTER EVOKER"),
            [3] = set("WARRIOR PALADIN HUNTER DEATHKNIGHT SHAMAN EVOKER"),
            [4] = set("WARRIOR PALADIN DEATHKNIGHT"),
            [6] = set("WARRIOR PALADIN SHAMAN"),
        },
    },
}
