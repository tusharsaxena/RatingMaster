local _, NS = ...
-- modules/TipLines.lua — the text on an item's own lines: what a stat gives your character, after the stat (spec §6.1).
--
--   TipLines.Build(answer, opts) -> { [the line's text] = the same with what it gives }, or nil when no line gives anything
--     opts   { list       StatLists.For's: which results and in which order. All of them but the "never" ones
--              ctx        Context.Get()'s
--              decimals   of a percentage
--              estimates  whether a figure from a published formula has its ~
--              color      fn(token) -> r, g, b; the skin's by default }
--   TipLines.Left(tip, n), TipLines.Right(tip, n)   the font strings of a line, looked up once
--   TipLines.Write(tip, texts) -> how many lines were written
--
-- WHICH LINE. The reader (modules/Reader.lua) kept what each line gives, by the text the client sent. A line of the
-- tooltip is looked up by its own text, so one the reader did not understand, or that another addon wrote, is left
-- alone. One that another addon only gave colors (EllesmereUI's Simplified Stats) is looked up without them, and keeps
-- them. One it put in other words is left alone. A line that was written no longer reads as it did, so it is never written twice.
--
-- THE KEY for full detail has no part in it: whether it is held or not, a line says the same.
--
-- HOW MUCH. A line's share of what the item gives (`answer.result`), so the lines and the block agree. A set
-- bonus is no part of the item: its worth is worked out alone, on top of what you wear.
--
-- A line's text is the one thing here that can be secret. It is asked for that before anything else, and passed over.

NS.TipLines = {}
local TipLines = NS.TipLines
local Compat, Text = NS.Compat, NS.TipText
local L = NS.L

local TB = LibStub and LibStub("LibKa0s-TooltipBlock-1.0", true)

-- ── What a line gives ─────────────────────────────────────────────────────────────────────────

-- The points a line gives, by catalog key. A stat that is no result of its own (a percentage printed as one, a
-- weapon skill) says all there is to say itself.
local function pointsOf(line)
    local out = {}
    for _, give in ipairs(line.gives) do
        if NS.Catalog.Get(give[1]).group then out[give[1]] = (out[give[1]] or 0) + give[2] end
    end
    return out
end

local function resultOf(line, points, answer, ctx)
    if not line.set then return answer.result end
    return NS.Converter.Convert(points, ctx, { without = line.set == "active" and points or nil })
end

-- The part of a result that comes from these points.
local function shareOf(row, points)
    local value = 0
    for _, part in ipairs(row.from) do
        local mine = points[part.key]
        if mine and part.amount ~= 0 then value = value + part.value * mine / part.amount end
    end
    return value
end

-- What to say after a line, in your order: { { text, key, rating }, ... }. A stat the line prints itself is left out,
-- but for a rating, which is worth a percentage the line does not say.
local function itemsOf(points, result, opts)
    local out = {}
    for _, entry in ipairs(opts.list) do
        local key, row = entry.key, result[entry.key]
        local shown = row and entry.when ~= "never"
        local rating = shown and points[key] and NS.Catalog.Get(key).rating ~= nil
        if shown and (rating or not points[key]) then
            local text, way = Text.Change(key, shareOf(row, points), opts.decimals)
            if row.estimate and opts.estimates then text = "~" .. text end
            if way ~= 0 then out[#out + 1] = { text = text, key = key, rating = rating } end
        end
    end
    return out
end

-- Whether a line of one number is a rating worth the same percentage wherever it counts: it needs no name then.
local function nameless(line, items)
    for _, item in ipairs(items) do
        if not item.rating or item.text ~= items[1].text then return false end
    end
    return #NS.LineText.Numbers(line.words) == 1
end

-- The game writes a stat's line on one row, however long, and the tooltip grows to fit. So a row that is full ends here.
-- What follows a sentence longer than a row is wrapped by the game along with it.
local ROW, NEXT = 60, "\n    "                          -- letters: most lines with two results still fit on one row

-- What the text looks like, one result or several: the one place to change it. `ends[i]` says that a row ends before
-- part `i`. inRows counts the letters it adds: two before the first part, one after each, one between two.
local function styled(color, parts, ends)
    local out = parts[1]
    for i = 2, #parts do out = out .. "," .. (ends[i] and NEXT or " ") .. parts[i] end
    return Text.Colored(color, "gtip.title", "(" .. out .. ")")
end

local function inRows(text, parts)
    local used = Text.Letters(text) + 2                   -- with " ("
    local whole, ends = used > ROW, {}
    for i, part in ipairs(parts) do
        local more = Text.Letters(part) + 1                                   -- with its comma, or the bracket
        local full = i > 1 and not whole and used + 1 + more > ROW
        ends[i] = full
        if i > 1 then used = full and #NEXT - 1 or used + 1 end
        used = used + more
    end
    return ends
end

-- "+203 mana", "+0.23% spell crit"; the one percentage alone where it needs no name.
local function partsOf(line, items)
    if nameless(line, items) then return { items[1].text } end
    local out = {}
    for i, item in ipairs(items) do out[i] = L["%s %s"]:format(item.text, Text.Word(item.key)) end
    return out
end

-- ── The line with it ──────────────────────────────────────────────────────────────────────────

local STOPS = { ".", "。" }    -- glyph: data

-- Before a sentence's own full stop, at the end of any other line.
local function joined(text, words)
    for _, stop in ipairs(STOPS) do
        if text:sub(-#stop) == stop then return text:sub(1, -#stop - 1) .. " " .. words .. stop end
    end
    return text .. " " .. words
end

--- @return table|nil texts
function TipLines.Build(answer, opts)
    local out, color = {}, opts.color or NS.SkinColor
    for text, line in pairs(answer.item.lines or {}) do
        local points = pointsOf(line)
        local items = next(points) and itemsOf(points, resultOf(line, points, answer, opts.ctx), opts)
        if items and items[1] then
            local parts = partsOf(line, items)
            out[text] = joined(text, styled(color, parts, inRows(text, parts)))
        end
    end
    return next(out) and out or nil
end

-- ── On the tooltip ────────────────────────────────────────────────────────────────────────────

-- [tooltip] = its font strings by line, for each side. The client makes each once and keeps it.
local LEFT, RIGHT = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })

local function stringOf(kept, find, tip, n)
    local have = kept[tip]
    if not have then
        have = {}
        kept[tip] = have
    end
    if not have[n] then have[n] = find(tip, n) end
    return have[n]
end

--- The font string at the left, or the right, of a line; nil when the tooltip has none there.
function TipLines.Left(tip, n) return stringOf(LEFT, TB.LeftLine, tip, n) end
function TipLines.Right(tip, n) return stringOf(RIGHT, TB.RightLine, tip, n) end

-- [texts] = { [a line's text with another addon's colors] = the same with what it gives, or false }. A bag item's
-- tooltip is filled about five times a second, so what was worked out once is kept.
local recolored = setmetatable({}, { __mode = "k" })

local function withColors(texts, text)
    if not text:find("|c", 1, true) then return nil end
    local have = recolored[texts]
    if not have then
        have = {}
        recolored[texts] = have
    end
    if have[text] == nil then
        local plain = NS.LineText.Plain(text)
        local with = texts[plain]
        -- What it gives stands after the line; in a sentence it stands before the stop, and the colors are let go.
        if with and with:sub(1, #plain) == plain then with = text .. with:sub(#plain + 1) end
        have[text] = with or false
    end
    return have[text] or nil
end

--- Only what is already on the tooltip is read and written: the client sizes it after every fill, by itself.
--- @return number written
function TipLines.Write(tip, texts)
    local written = 0
    for n = 2, TB.NumLines(tip) or 0 do                    -- the first line is the item's name
        local fs = TipLines.Left(tip, n)
        local text = fs and Compat.LineOf(fs)
        local with = text and (texts[text] or withColors(texts, text))
        if with then
            fs:SetText(with)
            written = written + 1
        end
    end
    return written
end
