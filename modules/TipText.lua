local _, NS = ...
-- modules/TipText.lua — the words and numbers the tooltip is written in. It takes plain values and answers text.
--
--   TipText.Total(key, value, decimals)    "203", "2.00%", "1.3"
--   TipText.Change(key, value, decimals)   "+16", "-0.50%", "0", and the way it goes: 1, -1 or 0, after rounding
--   TipText.Tone(key, way)                 the color token of a change
--   TipText.Word(key)                      a result inside a sentence: "+203 mana"
--   TipText.Short(key)                     the same as short as players say it: "+203 MP"
--   TipText.Plain(n)                       a number of points: "16", "13.4"
--   TipText.Letters(text)                  how many letters it has, not bytes
--   TipText.Colored(color, token, text)    the text in a token's color, as a part of a line; `color` is NS.SkinColor's like
--   TipText.Against(comparison, color)     the heading's words, and the names after them: { { text, letters }, ... }, colored;
--                                          no names for an item you are wearing
--   TipText.Column(slot), .Note(note), .Badge(comparison, source)
--
-- A whole sentence is one string to translate, so none is put together from parts.

NS.TipText = {}
local TipText = NS.TipText
local Compat = NS.Compat
local L = NS.L

-- ── Numbers ───────────────────────────────────────────────────────────────────────────────────

local PLACES = { regen = 1, speed = 2 }

local function formatOf(key) return NS.Catalog.Get(key).format end

-- `value`, never negative, as it is written; and whether that reads as nothing at all.
local function written(key, value, decimals)
    local format = formatOf(key)
    if format == "number" then
        local n = math.floor(value + 0.5)
        return Compat.GroupDigits(n), n == 0
    end
    local text = ("%." .. (PLACES[format] or decimals) .. "f"):format(value)
    return format == "percent" and text .. "%" or text, tonumber(text) == 0
end

--- @return string text, boolean nothing
function TipText.Total(key, value, decimals)
    local text, nothing = written(key, math.abs(value), decimals)
    return value < 0 and not nothing and "-" .. text or text, nothing
end

--- @return string text, number way
function TipText.Change(key, value, decimals)
    local text, nothing = written(key, math.abs(value), decimals)
    if nothing then return text, 0 end
    if value > 0 then return "+" .. text, 1 end
    return "-" .. text, -1
end

function TipText.Plain(n)
    local near = math.floor(n + 0.5)
    if math.abs(n - near) < 0.05 then return Compat.GroupDigits(near) end
    return ("%.1f"):format(n)
end

function TipText.Letters(text) return select(2, text:gsub("[^\128-\191]", "")) end

function TipText.Colored(color, token, text)
    local r, g, b = color(token)
    if type(r) ~= "number" then return text end
    local function hex(v) return math.floor(v * 255 + 0.5) end
    return ("|cff%02x%02x%02x%s|r"):format(hex(r), hex(g), hex(b), text)
end

-- A slower weapon is neither better nor worse.
local TASTE = { weaponSpeed = true }

function TipText.Tone(key, way)
    if way == 0 or TASTE[key] then return "gtip.value" end
    return way > 0 and "rtm.gain" or "rtm.loss"
end

--- 1 for a gain, -1 for a loss, 0 for no change, nil for a change that is neither.
function TipText.Verdict(key, way)
    if way ~= 0 and TASTE[key] then return nil end
    return way
end

-- ── A result inside a sentence ────────────────────────────────────────────────────────────────

local WORDS = {
    health = L["health"], mana = L["mana"], manaRegen = L["mana per 5s"], manaRegenResting = L["mana per 5s (not casting)"],
    healthRegen = L["health per 5s"], armor = L["armor"], attackPower = L["attack power"],
    rangedAttackPower = L["ranged attack power"], hit = L["hit"], crit = L["crit"], rangedHit = L["ranged hit"],
    rangedCrit = L["ranged crit"], haste = L["haste"], expertise = L["expertise"], weaponSkill = L["weapon skill"],
    weaponDps = L["weapon damage per second"], weaponSpeed = L["weapon speed"], spellDamage = L["spell damage"],
    holyDamage = L["holy damage"], fireDamage = L["fire damage"], natureDamage = L["nature damage"],
    frostDamage = L["frost damage"], shadowDamage = L["shadow damage"], arcaneDamage = L["arcane damage"],
    healing = L["healing"], spellHit = L["spell hit"], spellCrit = L["spell crit"], spellHaste = L["spell haste"],
    spellPenetration = L["spell penetration"], defense = L["defense"], dodge = L["dodge"], parry = L["parry"],
    block = L["block"], blockValue = L["block value"], fireResist = L["fire resistance"],
    natureResist = L["nature resistance"], frostResist = L["frost resistance"], shadowResist = L["shadow resistance"],
    arcaneResist = L["arcane resistance"], mastery = L["mastery"], versatility = L["versatility"], leech = L["leech"],
    avoidance = L["avoidance"], speed = L["speed"],
}

--- Attributes keep the capital the game gives them.
function TipText.Word(key) return WORDS[key] or NS.Catalog.Get(key).label end

-- For the item's own lines, which have to stay on one row (owner, 2026-12-30). A name that is short already is not here.
local SHORT = {
    health = L["HP"], mana = L["MP"], manaRegen = L["MP5"], manaRegenResting = L["MP5 (not casting)"], healthRegen = L["HP5"],
    attackPower = L["AP"], rangedAttackPower = L["RAP"], weaponDps = L["DPS"], spellDamage = L["spell dmg"],
    holyDamage = L["holy dmg"], fireDamage = L["fire dmg"], natureDamage = L["nature dmg"], frostDamage = L["frost dmg"],
    shadowDamage = L["shadow dmg"], arcaneDamage = L["arcane dmg"], spellPenetration = L["spell pen"],
    fireResist = L["fire res"], natureResist = L["nature res"], frostResist = L["frost res"],
    shadowResist = L["shadow res"], arcaneResist = L["arcane res"], versatility = L["vers"],
}

function TipText.Short(key) return SHORT[key] or TipText.Word(key) end

-- ── What it is compared with ──────────────────────────────────────────────────────────────────

local COLUMN = { [11] = L["Ring 1"], [12] = L["Ring 2"], [13] = L["Trinket 1"], [14] = L["Trinket 2"],
                 [16] = L["Main hand"], [17] = L["Off hand"] }
local NOTES = { leavesOffhandEmpty = L["Leaves your off hand empty"], leavesMainhandEmpty = L["Leaves your main hand empty"],
                weaponAgainstMainHand = L["Weapon damage and speed are against your main hand"] }

local HANDS = { 16, 17 }                                -- the two a two-hander takes off, in Comparer's order

local function named(text, color, token)
    return { text = color and TipText.Colored(color, token, text) or text, letters = TipText.Letters(text) }
end

-- A worn item by its name in its quality's color. Without a name it is its place, where that is known, or words that
-- are true of any.
local function nameOf(item, slot)
    if not item.name then return named(COLUMN[slot] or L["the item you wear"]) end
    return named(item.name, Compat.QualityColor, item.quality)
end

-- The one of two to swap out, with its place when both have the same name.
local function pickOf(columns, best)
    local column, other = columns[best], columns[3 - best]
    local out = nameOf(column.off[1], column.slot)
    if column.off[1].name and column.off[1].name == other.off[1].name then
        local place = " (" .. COLUMN[column.slot] .. ")"
        out.text, out.letters = out.text .. place, out.letters + TipText.Letters(place)
    end
    return out
end

local function wornOf(comparison)
    local columns, out = comparison.columns, {}
    if comparison.mode == "pair" then
        for i, column in ipairs(columns) do out[i] = nameOf(column.off[1], column.slot) end
        return out
    end
    for i, item in ipairs(columns[1].off) do out[i] = nameOf(item, comparison.mode == "hands" and HANDS[i] or nil) end
    return out
end

--- @return string head, table|nil names
function TipText.Against(comparison, color)
    if comparison.mode == "worn" then return L["You are wearing this"] end
    if comparison.mode == "empty" then return L["vs. Equipped"], { named(L["Empty slot"], color, "gtip.muted") } end
    if comparison.best then return L["Best swap"], { pickOf(comparison.columns, comparison.best) } end
    return L["vs. Equipped"], wornOf(comparison)
end

function TipText.Column(slot) return COLUMN[slot] end
function TipText.Note(note) return NOTES[note] end

-- ── The upgrade figure ────────────────────────────────────────────────────────────────────────

local FIGURE = { up = { L["Upgrade"], L["Upgrade %s"], "rtm.gain" }, down = { L["Downgrade"], L["Downgrade %s"], "rtm.loss" },
                 same = { L["No change"], nil, "gtip.muted" }, empty = { L["Empty slot"], nil, "rtm.gain" } }

-- The figure to show: the only column's or the better one's. Two that say the same are one; two that cannot be told
-- apart are none.
local function figureOf(comparison)
    local columns = comparison.columns
    local a, b = columns[1].upgrade, columns[2] and columns[2].upgrade
    if not columns[2] then return a end
    if comparison.best then return columns[comparison.best].upgrade end
    return a and b and a.kind == b.kind and a.percent == b.percent and a or nil
end

--- An empty slot is said without a figure too, unless the figure is switched off.
--- @return table|nil badge { text, token }
function TipText.Badge(comparison, source)
    local figure = figureOf(comparison)
    if not figure and comparison.mode == "empty" and source ~= "off" then figure = { kind = "empty" } end
    local how = figure and FIGURE[figure.kind]
    if not how then return nil end
    local percent = how[2] and figure.percent
    if not percent then return { text = how[1], token = how[3] } end
    local text = percent < 100 and ("%.1f%%"):format(percent) or Compat.GroupDigits(math.floor(percent + 0.5)) .. "%"
    return { text = how[2]:format(text), token = how[3] }
end
