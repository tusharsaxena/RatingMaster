local _, NS = ...
-- defaults/StatPalette.lua — the color of every stat, by family: a bright one for a stat an item prints itself and a dim
-- one for what its stats give. Data, and the two tables the profile's defaults are made of.
--
--   StatPalette.FAMILIES            { { label, { catalog key, bright, dim }, ... }, ... } in the order the settings show them
--   StatPalette.AMOUNT              an amount on a short line, by its sign. EllesmereUI's own, so that nothing changes for a
--                                   player who had its coloring on
--   StatPalette.Defaults()          bright, dim: two new tables, [catalog key] = { r, g, b, 1 }
--
-- NOT FROM THE SKIN, on purpose (docs/ARCHITECTURE.md, Documented deviations): a stat has one color in every skin, so that
-- it is learned by heart, and where EllesmereUI colors a stat ours is exactly its color (its FOREVER_STAT_HUES, read
-- 2027-01-02). It gives some stats the same one, and so do we (owner, 2027-01-02). "ours" marks a shade of our own, near the
-- closest relative, for a stat it has no color for.

NS.StatPalette = {}
local L = NS.L

NS.StatPalette.FAMILIES = {
    { label = L["Physical"],
      { "strength", "C79C6E", "9D8163" },
      { "attackPower", "FF8C42", "C3784C" },
      { "rangedAttackPower", "FF8C42", "C3784C" },
      { "weaponDps", "E8743A", "B96D49" },   -- ours
      { "weaponSpeed", "D9B48F", "AA927A" },   -- ours
    },
    { label = L["Hit"],
      { "hit", "FFA94D", "C48C54" },
      { "rangedHit", "E8A05A", "B48559" },   -- ours
      { "spellHit", "FFC384", "C49D75" },   -- ours
      { "expertise", "FFA94D", "C48C54" },
    },
    { label = L["Crit and Spirit"],
      { "crit", "FFD100", "C4A744" },
      { "rangedCrit", "EFC430", "B99E4A" },   -- ours
      { "spellCrit", "FFDB4D", "C5AE5A" },   -- ours
      { "spirit", "FFE082", "C5B176" },
    },
    { label = L["Agility and haste"],
      { "agility", "ABD473", "8CA86A" },
      { "haste", "7FE3D4", "74B2A8" },
      { "spellHaste", "A8EDE2", "8DB9B2" },   -- ours
    },
    { label = L["Health"],
      { "stamina", "EF5350", "C5605A" },
      { "health", "EF5350", "C5605A" },
      { "healthRegen", "E57373", "B66B69" },
    },
    { label = L["Mana"],
      { "intellect", "69CCF0", "65A2B9" },
      { "mana", "4FC3F7", "569CBD" },
      { "manaRegen", "4FC3F7", "569CBD" },
      { "manaRegenResting", "85D5F9", "76A8C0" },   -- ours
    },
    { label = L["Casting"],
      { "spellDamage", "C77DFF", "9D6EC2" },
      { "spellPenetration", "B39DDB", "9082AA" },
      { "healing", "4EC9B0", "569F8E" },
    },
    { label = L["Armor and skill"],
      { "armor", "B0BEC5", "8F989D" },
      { "defense", "B0BEC5", "8F989D" },
      { "weaponSkill", "B0BEC5", "8F989D" },
    },
    { label = L["Avoidance"],
      { "dodge", "64B5F6", "5F92BC" },
      { "parry", "64B5F6", "5F92BC" },
      { "block", "64B5F6", "5F92BC" },
      { "blockValue", "64B5F6", "5F92BC" },
    },
    { label = L["Magic schools"],
      { "holyDamage", "FFF2B0", "C6BE94" },
      { "fireDamage", "FF6B35", "C46444" },
      { "natureDamage", "4CAF50", "579457" },
      { "frostDamage", "3FC7EB", "509EB5" },
      { "shadowDamage", "A335EE", "9658CA" },
      { "arcaneDamage", "FF7EB6", "C47092" },
      { "fireResist", "FF6B35", "C46444" },
      { "natureResist", "4CAF50", "579457" },
      { "frostResist", "3FC7EB", "509EB5" },
      { "shadowResist", "A335EE", "9658CA" },
      { "arcaneResist", "FF7EB6", "C47092" },
    },
    { label = L["Retail only"],
      { "mastery", "D0A0F0", "A485B9" },   -- ours
      { "versatility", "E8D2A6", "B5A78B" },   -- ours
      { "leech", "E59A9A", "B28080" },   -- ours
      { "avoidance", "64B5F6", "5F92BC" },   -- ours
      { "speed", "81C784", "719E72" },   -- ours
    },
}

NS.StatPalette.AMOUNT = { plus = "1EFF00", minus = "FF2020", unsigned = "FFFFFF" }

local function color(hex)
    local function part(at) return tonumber(hex:sub(at, at + 1), 16) / 255 end
    return { part(1), part(3), part(5), 1 }
end

function NS.StatPalette.Defaults()
    local bright, dim = {}, {}
    for _, family in ipairs(NS.StatPalette.FAMILIES) do
        for _, stat in ipairs(family) do
            bright[stat[1]], dim[stat[1]] = color(stat[2]), color(stat[3])
        end
    end
    return bright, dim
end
