local _, NS = ...
-- modules/Reader.lua — an item link in, the item's stats and what could not be counted out (spec §4).
--
--   Reader.Read(link) -> Item, or nil and why
--     Item = { link, name, quality, equipLoc, classID, subClassID,   the first two nil where the client has none
--              stats = { [catalogKey] = n },                       results' keys and Catalog.INPUTS' keys
--              use = { stats, seconds, cooldown, share } | nil,    a "Use:" effect (modules/UseEffect.lua); not in `stats`
--              uncounted = { { kind = "use"|"proc"|"set"|"unknown", text, active } },
--              set = { id, name, worn, total } | nil,
--              lines = { [text] = { gives = { { key, amount }, ... }, words, set = "active"|"inactive"|"use" } },
--              barred = true when the item names classes or races and you are none of them }
--     why  = "pending"   the client has not got the item yet: ask again
--            "secret"    something in it may not be read: show nothing, and do not keep the answer
--            nil         not something you wear
--
-- `active` is on a set bonus alone: whether you have it now. `lines` is what each line of the tooltip gives, by its
-- text as the client sent it, for modules/TipLines.lua. A set bonus and a use effect are in it, though no stat of the item's.
--
-- Each stat is counted once. C_Item.GetItemStats comes first; a stat it leaves out is read from the
-- tooltip's lines (modules/LineText.lua). How the two are joined is Compat.SettleStat's, not this file's.
-- The link is passed on whole and never cut down to the item id: its fields carry the suffix, the level and
-- the enchant.

NS.Reader = {}
local Reader = NS.Reader
local Compat, LineText, Catalog = NS.Compat, NS.LineText, NS.Catalog

-- Equip locations that hold nothing to compare.
local NOT_GEAR = {
    [""] = true, INVTYPE_NON_EQUIP = true, INVTYPE_NON_EQUIP_IGNORE = true, INVTYPE_BAG = true, INVTYPE_QUIVER = true,
    INVTYPE_AMMO = true, INVTYPE_BODY = true, INVTYPE_TABARD = true, INVTYPE_PROFESSION_TOOL = true,
    INVTYPE_PROFESSION_GEAR = true, INVTYPE_EQUIPABLESPELL_OFFENSIVE = true, INVTYPE_EQUIPABLESPELL_UTILITY = true,
    INVTYPE_EQUIPABLESPELL_DEFENSIVE = true, INVTYPE_EQUIPABLESPELL_WEAPON = true,
}

-- ── What GetItemStats said ────────────────────────────────────────────────────────────────────

local keysOf                   -- GetItemStats key -> the catalog keys it counts toward, built once

local function buildKeys()
    keysOf = {}
    for _, list in ipairs({ Catalog.List(), Catalog.Inputs() }) do
        for _, row in ipairs(list) do
            for _, stat in ipairs(row.stats) do
                keysOf[stat] = keysOf[stat] or {}
                table.insert(keysOf[stat], row.key)
            end
        end
    end
end

-- Catalog key -> what its GetItemStats keys add up to, and the largest of them.
local function fromStats(stats)
    if not keysOf then buildKeys() end
    local sum, most = {}, {}
    for stat, value in pairs(stats or {}) do
        for _, key in ipairs(keysOf[stat] or {}) do
            sum[key] = (sum[key] or 0) + value
            most[key] = math.max(most[key] or value, value)
        end
    end
    return sum, most
end

-- ── What the lines say ────────────────────────────────────────────────────────────────────────

local function note(read, kind, line, active)
    read.uncounted[#read.uncounted + 1] = { kind = kind, text = LineText.Plain(line.text), active = active }
end

local function count(read, line, gives)
    local into = line.kind == "added" and read.added or read.own
    for _, give in ipairs(gives) do into[give[1]] = (into[give[1]] or 0) + give[2] end
end

-- A stat the client grays does nothing for you: another specialization's main attribute. GetItemStats counts it all the
-- same (Retail's glaives list Intellect), so it is kept in mind to leave out.
local function idle(read, line)
    for _, give in ipairs(LineText.Match(line.text) or {}) do read.idle[give[1]] = true end
end

local function isIdle(read, key) return read.idle[key] and not read.own[key] end

-- What a line was understood to give, kept for the text written after it.
local function remember(read, line, gives, words, set)
    if gives and gives[1] then read.lines[line.text] = { gives = gives, words = words or line.text, set = set } end
end

-- A set's heading or one of its bonuses. True when the line was one.
local function readSet(read, line)
    local state, words = LineText.Set(line.text)
    if state then
        remember(read, line, LineText.Match(words), words, state)
        note(read, "set", line, state == "active")
        return true
    end
    local name, worn, total = LineText.SetName(line.text)
    if not name then return false end
    read.set = { name = name, worn = worn, total = total }
    return true
end

-- A "Use:" effect that raises a stat for a while. True when nothing of it is left to list as not counted.
local function readUse(read, line)
    if read.use or line.gray then return false end
    local use, more = NS.UseEffect.Read(read.link, line.text)
    if not use then return false end
    local gives = {}
    for key, amount in pairs(use.stats) do gives[#gives + 1] = { key, amount } end
    read.use = use
    remember(read, line, gives, nil, "use")
    return not more
end

local function readEffect(read, kind, line)
    if kind ~= "use" or not readUse(read, line) then note(read, kind, line) end
end

local function readLine(read, line)
    local speed = line.right and LineText.Speed(line.right)
    if speed then read.own.weaponSpeed = speed end
    if readSet(read, line) then return end
    local trigger, rest = LineText.Trigger(line.text)
    if rest == "" then read.pending = true end             -- the effect's words are still on their way
    local kind = trigger or line.kind
    if kind == "use" or kind == "proc" then return readEffect(read, kind, line) end
    if line.gray or kind == "off" then return idle(read, line) end
    local gives = LineText.Match(line.text)
    if gives then
        remember(read, line, gives)
        return count(read, line, gives)
    end
    if kind == "equip" or kind == "added" or LineText.LooksLikeStat(line.text) then
        read.unmatched[#read.unmatched + 1] = line
    end
end

-- An effect whose words never come is listed as not counted in the end, like the percentages below. By the clock: a bag
-- item is read five times a second. It ends before modules/ItemTip.lua stops asking, which is after three seconds.
local EMPTY_WAIT = 2.5
local since = {}                                           -- [link] = when its words were first missing
local function stillEmpty(read)
    if not read.pending then return false end
    local now = GetTime()
    since[read.link] = since[read.link] or now
    return now - since[read.link] < EMPTY_WAIT
end

local function readLines(lines, link)
    local read = { link = link, own = {}, added = {}, idle = {}, unmatched = {}, uncounted = {}, lines = {} }
    for i = 2, #lines do                                   -- the first line is the item's name
        read.barred = read.barred or lines[i].barred or nil
        if lines[i].text ~= "" or lines[i].right then readLine(read, lines[i]) end
    end
    return read
end

-- ── Joining the two ───────────────────────────────────────────────────────────────────────────

-- What GetItemStats counted that no matched line accounts for, per GetItemStats key. A rating the item prints as a
-- percentage is accounted for by that line.
local function leftOver(read, stats)
    local out = {}
    for stat, value in pairs(stats or {}) do
        local key = keysOf[stat] and keysOf[stat][1]
        if key and not isIdle(read, key) then
            local own, added = read.own[key] or 0, read.added[key] or 0
            out[stat] = Compat.SettleStat(value, value, own, added) - own - added
        end
    end
    for _, row in ipairs(Catalog.INPUTS) do
        if row.repeats and read.own[row.key] then out[row.repeats] = nil end
    end
    return out
end

-- Whether an unmatched line is only GetItemStats' number in words no client string holds: one of the
-- line's numbers is an amount still unaccounted for. Each amount answers for one line, and none for an enchant's
-- where GetItemStats leaves enchants out. Answers the GetItemStats key.
local function accounted(line, left)
    if line.kind == "added" and not Compat.StatsMayHoldEnchants() then return nil end
    for _, n in ipairs(LineText.Numbers(line.text)) do
        for stat, value in pairs(left) do
            if n ~= 0 and math.abs(value - n) < 0.001 then
                left[stat] = nil
                return stat
            end
        end
    end
    return nil
end

-- The one stat an unmatched line can be about: its only number is one amount still unaccounted for and no other's,
-- and no other unmatched line has that number. Anything less sure is no stat to write beside the line.
local function certain(line, read, left)
    local numbers, only = LineText.Numbers(line.text), nil
    if #numbers ~= 1 then return nil end
    for stat, value in pairs(left) do
        if math.abs(value - numbers[1]) < 0.001 then
            if only then return nil end
            only = stat
        end
    end
    for _, other in ipairs(read.unmatched) do
        for _, n in ipairs(other ~= line and LineText.Numbers(other.text) or {}) do
            if n == numbers[1] then return nil end
        end
    end
    return only, numbers[1]
end

local function givesOf(stat, amount)
    local out = {}
    for i, key in ipairs(keysOf[stat]) do out[i] = { key, amount } end
    return out
end

local function settle(read, sum, most)
    local keys, out = {}, {}
    for _, from in ipairs({ sum, read.own, read.added }) do
        for key in pairs(from) do keys[key] = true end
    end
    for key in pairs(keys) do
        local value = Compat.SettleStat(not isIdle(read, key) and sum[key] or nil, most[key], read.own[key] or 0, read.added[key] or 0)
        if value ~= 0 then out[key] = value end
    end
    return out
end

-- The item's own line that prints a percentage GetItemStats already gave as a rating is the same stat twice. An
-- enchant's is not: GetItemStats leaves enchants out.
local function dropTwins(out, stats, added)
    for _, row in ipairs(Catalog.INPUTS) do
        if row.repeats and stats and stats[row.repeats] then out[row.key] = added[row.key] end
    end
end

-- Whether a percentage nobody could read may only be waiting for a spell's words. Asked a few times at most: the
-- client may never answer, and the item is better shown with the line listed as not counted.
local waits = 10
local function awaited(read, missing)
    if not missing or waits == 0 then return false end
    for _, line in ipairs(read.unmatched) do
        if line.text:find("%", 1, true) then
            waits = waits - 1
            return true
        end
    end
    return false
end

-- The two sources made into one table of stats. Lines neither could explain are noted on the way.
local function join(read, stats)
    local sum, most = fromStats(stats)
    local left = leftOver(read, stats)
    for _, line in ipairs(read.unmatched) do
        local stat, amount = certain(line, read, left)
        if not accounted(line, left) then
            note(read, "unknown", line)
        elseif stat then
            remember(read, line, givesOf(stat, amount))
        end
    end
    local out = settle(read, sum, most)
    dropTwins(out, stats, read.added)
    return out
end

--- @param link string the item's full link
--- @return table|nil item, string|nil why
function Reader.Read(link)
    if Compat.IsSecret(link) then return nil, "secret" end
    if type(link) ~= "string" then return nil end
    local facts, why = Compat.ItemFacts(link)
    if not facts then return nil, why end
    if NOT_GEAR[facts.equipLoc or ""] then return nil end
    local stats = Compat.ItemStats(link)
    local lines, whyLines = Compat.ItemLines(link)
    if whyLines or not (lines or stats) then return nil, whyLines or "pending" end

    local missing = LineText.Refresh()
    local read = readLines(lines or {}, link)
    if stillEmpty(read) or awaited(read, missing) then return nil, "pending" end
    local out = join(read, stats)
    if read.set then read.set.id = facts.setID end
    return { link = link, name = facts.name, quality = facts.quality, equipLoc = facts.equipLoc, classID = facts.classID, subClassID = facts.subClassID,
             stats = out, use = read.use, uncounted = read.uncounted, set = read.set, barred = read.barred,
             lines = read.lines, wordless = read.pending }
end
