local _, NS = ...
-- defaults/Formulas_Forever.lua — the conversions no WoW Forever client function answers, as Blizzard's own
-- character sheet works them out. Data only, read at CALL time through the character's context
-- (modules/Context.lua), which carries this table on Forever and nothing on Retail.
--
-- Source, for every number here: Blizzard's interface code, github.com/Gethe/wow-ui-source, branch forever,
-- Interface/AddOns/Blizzard_UIPanels_Game/Camelot/PaperDollFrameStats.lua and PaperDollFrameConstants.lua,
-- read 2026-12-30. The name after each number is Blizzard's. None is a published formula, so none is an
-- estimate.

NS.Formulas_Forever = {
    FIRST_POINTS = 20,          -- INTELLECT_BREAK, STAMINA_BREAK: each of the first 20 gives 1
    MANA_PER_INTELLECT = 15,    -- MANA_PER_INTELLECT, past the first 20
    ARMOR_PER_AGILITY = 2,      -- ARMOR_PER_AGILITY
    STRENGTH_PER_BLOCK = 20,    -- BLOCK_VALUE_PER_STRENGTH: 1 block value for each 20, rounded down
    STANDING = 0.75,            -- spiritStandingPenalty: Spirit's health regen while you stand
    DODGE_UNIT = 100,           -- GetDodgeChanceFromAttribute answers a fraction here and a percentage on Retail
}
local F = NS.Formulas_Forever

-- The classes whose Intellect line has no mana in it, and whose Spirit line has none either.
F.NO_MANA = { WARRIOR = true, ROGUE = true }

-- The classes whose Strength line names block value: WARRIOR_, PALADIN_ and SHAMAN_STRENGTH_TOOLTIP in the
-- client's strings (Ketho/BlizzardInterfaceResources, branch forever).
F.SHIELD_CLASSES = { WARRIOR = true, PALADIN = true, SHAMAN = true }

-- Weapon subclass (Enum.ItemWeaponSubclass) -> the catalog's skill input: WEAPON_SUBCLASS_TO_SKILL_ID.
F.WEAPON_CLASS = 2              -- Enum.ItemClass.Weapon
F.SKILL_OF = {
    [0] = "skillAxes", [1] = "skillTwoHandedAxes", [2] = "skillBows", [3] = "skillGuns", [4] = "skillMaces",
    [5] = "skillTwoHandedMaces", [6] = "skillPolearms", [7] = "skillSwords", [8] = "skillTwoHandedSwords",
    [10] = "skillStaves", [13] = "skillFistWeapons", [15] = "skillDaggers", [16] = "skillThrown",
    [18] = "skillCrossbows", [19] = "skillWands",
}
