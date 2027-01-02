local _, NS = ...
-- modules/TipLines.lua — the text on an item's own lines: what a stat gives your character, after the stat (spec §6.1).
--
--   TipLines.Build(answer, opts) -> texts, keyed
--     texts  { [the line's text] = the same in its colors and with what it gives }, or nil when no line changes
--     keyed  whether the key for full detail changes them: some line gives a result your list has as "shift"
--     opts   { list       StatLists.For's: which results and in which order. The "always" ones
--              detail     whether full detail is on: the "shift" ones too
--              ctx        Context.Get()'s
--              decimals   of a percentage
--              estimates  whether a figure from a published formula has its ~
--              color      fn(token) -> r, g, b; the skin's by default
--              own        fn(text, line) -> the line's text with its names in color; as the game wrote it by default
--              name       fn(key, words) -> a name in what it gives, in color; gray like the rest by default
--              silent     whether nothing is added after a line }
--   TipLines.Left(tip, n), TipLines.Right(tip, n)   the font strings of a line, looked up once
--   TipLines.Write(tip, texts) -> how many lines were written
--
-- WHICH LINE. The reader (modules/Reader.lua) kept what each line gives, by the text the client sent. A line of the
-- tooltip is looked up by its own text, so one the reader did not understand, or that another addon wrote, is left
-- alone. One that another addon only gave colors (EllesmereUI's Simplified Stats) is looked up without them, and keeps
-- them unless `own` gave it ours. One it put in other words is left alone. A line that was written no longer reads as it did, so it is never written twice.
--
-- SHORT (owner, 2026-12-30). A line names the results set to Always, in short names (TipText.Short), and the key for full
-- detail adds those set to With Shift. A line that gives only such ones is as the game wrote it until then.
--
-- HOW MUCH. A line's share of what the item gives (`answer.result`), so the lines and the block agree. A set
-- bonus is no part of the item: its worth is worked out alone, on top of what you wear. So is a "Use:" effect's, as it is
-- while the effect is up.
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

-- One result of a line, { text, key, rating }, or nil. A stat the line prints itself is left out, but for a rating, which is
-- worth a percentage the line does not say.
local function itemOf(entry, points, result, opts)
    local key, row = entry.key, result[entry.key]
    if not row or entry.when == "never" then return nil end
    local rating = points[key] and NS.Catalog.Get(key).rating ~= nil
    if points[key] and not rating then return nil end
    local text, way = Text.Change(key, shareOf(row, points), opts.decimals)
    if way == 0 then return nil end
    if row.estimate and opts.estimates then text = "~" .. text end
    return { text = text, key = key, rating = rating }
end

-- What to say after a line, in your order, and whether the key changes it.
local function itemsOf(points, result, opts)
    local out, keyed = {}, false
    for _, entry in ipairs(opts.list) do
        local waits = entry.when == "shift"
        if not (waits and keyed and not opts.detail) then          -- one that waits is enough to know
            local item = itemOf(entry, points, result, opts)
            keyed = keyed or (waits and item ~= nil)
            if item and (opts.detail or not waits) then out[#out + 1] = item end
        end
    end
    return out, keyed
end

-- Whether a line of one number is a rating worth the same percentage wherever it counts: it needs no name then.
local function nameless(line, items)
    for _, item in ipairs(items) do
        if not item.rating or item.text ~= items[1].text then return false end
    end
    return #NS.LineText.Numbers(line.words) == 1
end

-- What the text looks like, one result or several: the one place to change it. Quiet gray and no sign before it, so the item's
-- own words lead (owner, 2026-12-30). The game wraps a stat's line at the tooltip's width, so no row is ended here.
-- With `name` every piece has its color to itself: one inside another would end it. What a bonus you do not have would give
-- stays gray whole.

-- "+203 MP, +0.23% spell crit"; the one percentage alone where it needs no name.
local function addedTo(line, items, gray, name)
    if nameless(line, items) then return gray(items[1].text) end
    local out, named = {}, name and line.set ~= "inactive"
    for i, item in ipairs(items) do
        local word = Text.Short(item.key)
        if named then
            out[i] = L["%s %s"]:format(gray(item.text), name(item.key, word))
        else
            out[i] = L["%s %s"]:format(item.text, word)
        end
    end
    if named then return table.concat(out, gray(", ")) end
    return gray(table.concat(out, ", "))
end

-- ── The line with it ──────────────────────────────────────────────────────────────────────────

-- fn(words) -> the words in the skin's gray, which is asked for once, by the first line that needs it.
local function graying(color)
    local front
    return function(words)
        front = front or Text.Colored(color, "gtip.muted", ""):sub(1, -3)
        return front ~= "" and front .. words .. "|r" or words
    end
end

-- What stands after a line, with the space before it, or "" for nothing; and whether the key changes it.
local function after(line, answer, opts, gray)
    local points = not opts.silent and pointsOf(line)
    if not (points and next(points)) then return "", false end
    local items, keyed = itemsOf(points, resultOf(line, points, answer, opts.ctx), opts)
    return items[1] and " " .. addedTo(line, items, gray, opts.name) or "", keyed
end

--- @return table|nil texts, boolean keyed
function TipLines.Build(answer, opts)
    local out, keyed, gray = {}, false, graying(opts.color or NS.SkinColor)
    for text, line in pairs(answer.item.lines or {}) do
        local added, more = after(line, answer, opts, gray)
        local with = (opts.own and opts.own(text, line) or text) .. added
        keyed = keyed or more
        if with ~= text then out[text] = with end
    end
    return next(out) and out or nil, keyed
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
        -- A line we did not color keeps the other addon's colors, and what it gives stands after it.
        if with and with:sub(1, #plain) == plain then with = text .. with:sub(#plain + 1) end
        have[text] = with and with ~= text and with or false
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
