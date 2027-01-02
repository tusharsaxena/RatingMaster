local _, NS = ...
-- modules/StatColors.lua — the color of a stat's name: bright on the item's own lines, dim in what they give. The colors are the
-- profile's `colors`, which start as defaults/StatPalette.lua's.
--
--   StatColors.Ours()                      whether the item's own stats are ours to color: the switch is on, and the player has
--                                          not left them to EllesmereUI while it does color them
--   StatColors.Code(key, bright)           "|cffrrggbb" of a catalog result
--   StatColors.Paint(key, bright, words)   the words in it; from " (" on, as in "MP5 (not casting)", they are left out of it
--   StatColors.Printed(item, columns)      { [catalog key] = true }: the results the item prints itself, or one that would come off
--                                          for it does. `columns` are modules/Comparer.lua's
--   StatColors.Line(text, line, primary, amounts)   the line with its names bright, and with `amounts` "signed" a short line's
--                                          amounts green, red or white; `text` itself when there is nothing to color
--   StatColors.Spans(text, line, primary)  where the names of a line's stats stand in its text: { { from, to, key }, ... } in
--                                          order, or nil. `line` is modules/Reader.lua's, `primary` Context.Get()'s
--
-- THE NAME IS THE CLIENT'S (LineText.Names), so no English is typed here and every language works. It has to stand in the line
-- as a word of its own. A short line whose name the client has in no string ("+10 to All Resistances") is a name from
-- its amount on. A sentence that says it in other words has none, and keeps its colors.
--
-- ONE NAME, SEVERAL STATS. Hit is melee, ranged and spell hit: the first in the catalog's order lends its color. Two
-- names are not any one stat's: Retail's "Primary Stat" is your own main attribute's, and "All Resistances" has Spell
-- penetration's, as EllesmereUI gives it.

NS.StatColors = {}
local StatColors = NS.StatColors

function StatColors.Ours()
    local colors = NS.Live.colors
    return colors.own and not (colors.source == "ellesmere" and NS.Compat.EllesmereColors())
end

function StatColors.Code(key, bright)
    local colors = NS.Live.colors
    local c = (bright and colors.bright or colors.dim)[key]
    return ("|cff%02x%02x%02x"):format(c[1] * 255 + 0.5, c[2] * 255 + 0.5, c[3] * 255 + 0.5)
end

function StatColors.Paint(key, bright, words)
    local at = words:find(" (", 1, true)
    return StatColors.Code(key, bright) .. words:sub(1, (at or 0) - 1) .. "|r" .. (at and words:sub(at) or "")
end

-- ── Whose color a name has ────────────────────────────────────────────────────────────────────

local MAIN = { [1] = "strength", [2] = "agility", [4] = "intellect" }      -- by the client's attribute index

-- `keys`: the results a name stands for, in catalog order.
local function ownerOf(keys, primary)
    local has, mains = {}, 0
    for _, key in ipairs(keys) do
        has[key] = true
        if NS.Catalog.Get(key).main then mains = mains + 1 end
    end
    if has.fireResist and has.arcaneResist then return "spellPenetration" end
    local own = MAIN[primary]
    return mains > 1 and has[own or ""] and own or keys[1]
end

-- The results a stat stands for, into `given`: itself, or what an input gives. Answers the input's row.
local function addResults(given, key)
    local row = NS.Catalog.Get(key)
    if row.group then
        given[key] = true
        return nil
    end
    for _, result in ipairs(row.gives) do given[result] = true end
    return row
end

-- The results a line gives, in catalog order, and the inputs among its stats.
local function resultsOf(line)
    local given, inputs, out = {}, {}, {}
    for _, give in ipairs(line.gives) do inputs[#inputs + 1] = addResults(given, give[1]) end
    for _, row in ipairs(NS.Catalog.List()) do
        if given[row.key] then out[#out + 1] = row.key end
    end
    return out, inputs
end

-- { { name, owner }, ... }, the longest first, so that "Block Value" is not found as "Block".
local function namesOf(keys, inputs, primary)
    local holders, out = {}, {}
    local function hold(names, key)
        for _, name in ipairs(names) do
            if not holders[name] then
                holders[name] = {}
                out[#out + 1] = { name }
            end
            table.insert(holders[name], key)
        end
    end
    for _, key in ipairs(keys) do hold(NS.LineText.Names(key), key) end
    for _, row in ipairs(inputs) do hold(NS.LineText.Names(row.key), row.gives[1]) end
    for _, one in ipairs(out) do one[2] = ownerOf(holders[one[1]], primary) end
    table.sort(out, function(a, b)
        if #a[1] ~= #b[1] then return #a[1] > #b[1] end
        return a[1] < b[1]
    end)
    return out
end

-- ── Where it stands ───────────────────────────────────────────────────────────────────────────

-- Whether a name that ends in a letter goes on with one. Letters of other alphabets join words in some languages and not in
-- others, and count as no more of it.
local function cutsWord(text, name, from, to)
    return (name:find("^%a") and text:sub(from - 1, from - 1):find("%a") or name:find("%a$") and text:sub(to + 1, to + 1):find("%a")) ~= nil
end

local function free(spans, from, to)
    for _, one in ipairs(spans) do
        if from <= one[2] and to >= one[1] then return false end
    end
    return true
end

local function placeOf(text, name, spans)
    local from, to = text:find(name, 1, true)
    while from do
        if not cutsWord(text, name, from, to) and free(spans, from, to) then return from, to end
        from, to = text:find(name, from + 1, true)
    end
end

-- What follows the amount of a short line, when it is words alone.
local function afterAmount(text)
    local from, rest = text:match("^[+-]?%d[%d.,]*%%?%s*()([^%d|]+)$")
    if not rest then return nil end
    rest = rest:gsub("[%s.]+$", "")
    if rest ~= "" then return from, from + #rest - 1 end
end

--- @return table|nil spans
function StatColors.Spans(text, line, primary)
    local keys, inputs = resultsOf(line)
    if not keys[1] then return nil end
    local spans, found, lower = {}, {}, text:lower()
    for _, one in ipairs(namesOf(keys, inputs, primary)) do
        local from, to
        if not found[one[2]] then from, to = placeOf(lower, one[1], spans) end
        if from then
            found[one[2]] = true
            spans[#spans + 1] = { from, to, one[2] }
        end
    end
    if not spans[1] then
        local from, to = afterAmount(text)
        if not from then return nil end
        spans[1] = { from, to, ownerOf(keys, primary) }
    end
    table.sort(spans, function(a, b) return a[1] < b[1] end)
    return spans
end

-- ── The line in its colors ────────────────────────────────────────────────────────────────────

local AMOUNT = {}
for kind, hex in pairs(NS.StatPalette.AMOUNT) do AMOUNT[kind] = "|cff" .. hex:lower() end

local function signed(sign, amount)
    local digits, tail = amount:match("^(.-)([.,]*)$")
    return (sign == "-" and AMOUNT.minus or AMOUNT.plus) .. sign .. digits .. "|r" .. tail
end

-- The words between two names, with their amounts in color.
local function between(words, first)
    words = words:gsub("([+-])(%d[%d.,]*%%?)", signed)
    if first then words = words:gsub("^%d[%d.,]*%%?", AMOUNT.unsigned .. "%0|r") end
    return words
end

--- @return string text
function StatColors.Line(text, line, primary, amounts)
    if line.set == "inactive" or text:find("|c", 1, true) then return text end
    local spans = StatColors.Spans(text, line, primary)
    if not spans then return text end
    local short = amounts == "signed" and text:find("^[+-]?%d") ~= nil
    local out, at = {}, 1
    for _, one in ipairs(spans) do
        local words = text:sub(at, one[1] - 1)
        out[#out + 1] = short and between(words, at == 1) or words
        out[#out + 1] = StatColors.Code(one[3], true) .. text:sub(one[1], one[2]) .. "|r"
        at = one[2] + 1
    end
    local rest = text:sub(at)
    out[#out + 1] = short and between(rest) or rest
    return table.concat(out)
end

-- ── What an item prints ───────────────────────────────────────────────────────────────────────

local function addPrinted(out, item)
    for key, amount in pairs(item.stats) do
        if amount ~= 0 then addResults(out, key) end
    end
    for _, line in pairs(item.lines or {}) do
        if line.set ~= "inactive" then
            for _, give in ipairs(line.gives) do addResults(out, give[1]) end
        end
    end
end

--- @return table printed
function StatColors.Printed(item, columns)
    local out = {}
    addPrinted(out, item)
    for _, column in ipairs(columns) do
        for _, off in ipairs(column.off) do addPrinted(out, off) end
    end
    return out
end
