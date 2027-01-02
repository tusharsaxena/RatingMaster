local _, NS = ...
-- modules/LineText.lua — what a tooltip line says, told by the client's own strings.
--
--   LineText.Match(text)   the stats a line gives as { { key, amount }, ... }; an empty list for a line
--                          that is known and gives no stat; nil for a line no client string writes
--   LineText.Refresh()     ask again for the words the client had not fetched; true while some are missing. Once
--                          before each item, since they come late
--   LineText.Step()        learn a few more of the client's strings; true when there are none left to learn
--   LineText.Numbers(text) the numbers in a line, in order
--   LineText.Plain(text)   the line without color codes and pictures
--   LineText.Trigger(text) "equip" | "use" | "proc" by the line's first words, else nil
--   LineText.Set(text)     "active" or "inactive" for a set bonus line and the bonus in its own words, else nil
--   LineText.SetName(text) name, worn, total off a set's heading line, else nil
--   LineText.Names(key)    the client's own names for a catalog row, in lower case. One list, kept: read it, never write to it
--   LineText.Speed(text)   the attack speed off the text at the right of a weapon's damage line, else nil
--
-- A string the client writes a line with ("%c%s Intellect") and the line itself ("+13 Intellect") are both
-- brought to one shape, "+# intellect", so a line is found by one table lookup in any language and no
-- English is typed here. The table is built once: strings do not change in a session. It takes a few milliseconds, so
-- modules/ItemTip.lua has it built a few rows a frame after the start, and a read that comes before finishes it at once.
-- An equip effect prints its spell's description instead, so those words are asked for by the spell's id
-- (Catalog.INPUTS' `spells`). The client fetches them, and they are added when they arrive.
--
-- An enchant's words are in no string either: "Stamina +4 and Armor +32". A stat's name is known before its amount
-- as well as after, and a line that joins several is read part by part. Unless every part is a stat with a
-- name the client gave, the line gives nothing and is listed as not counted.

NS.LineText = {}
local LineText = NS.LineText
local Compat = NS.Compat

-- ── One shape for a string and a line ─────────────────────────────────────────────────────────

local NBSP, THIN = "\194\160", "\226\128\175"      -- the two unbreakable spaces, also thousands marks    -- glyph: data

local function plain(text)
    -- Most lines are plain already.
    if not (text:find("|", 1, true) or text:find("%s%s") or text:find("[\n\t]") or text:find("^%s") or text:find("%s$")) then
        return text
    end
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn.-:", ""):gsub("|r", "")
    text = text:gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|n", " ")
    return (text:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
end

local lastText, lastPlain      -- every question below asks this first, several of them about one line

--- @return string text without color codes, pictures and line breaks
function LineText.Plain(text)
    if text ~= lastText then lastText, lastPlain = text, plain(text) end
    return lastPlain
end

-- "1,689" and "1.689" are 1689, "2.60" and "2,60" are 2.6: thousands come in threes, and no line prints
-- three decimals.
local function toNumber(run)
    local whole, part = run:match("^(.-)[.,](%d%d?)$")
    whole = (whole or run):gsub("%D", "")
    return tonumber(part and (whole .. "." .. part) or whole)
end

-- A number ends at its last digit: "16." is 16 and the sentence's own stop.
local function shape(text)
    local numbers = {}
    text = LineText.Plain(text)
    -- Few texts hold one, and the client's strings are some hundreds of texts at once.
    if text:find(NBSP, 1, true) or text:find(THIN, 1, true) then
        text = text:gsub(NBSP .. "(%d%d%d)", "%1"):gsub(THIN .. "(%d%d%d)", "%1")
        text = text:gsub(NBSP, " "):gsub(THIN, " ")
    end
    text = text:gsub("%d[%d.,]*", function(run)
        local digits, tail = run:match("^(.-)([.,]*)$")
        numbers[#numbers + 1] = toNumber(digits)
        return "#" .. tail
    end)
    return (text:lower():gsub("%.$", "")), numbers
end

-- ── The client's strings ──────────────────────────────────────────────────────────────────────

-- A global string by name, or nil: absent, empty or secret.
local function global(name)
    local text = Compat.Resolve(name)
    if Compat.IsSecret(text) or type(text) ~= "string" or text == "" then return nil end
    return text
end

local prefixes = {}            -- [a trigger's string] = the same, plain

-- The words after a trigger ("Equip: "), or nil when the line does not start with it.
local function after(text, name)
    local prefix = global(name)
    if not prefix then return nil end
    if not prefixes[prefix] then prefixes[prefix] = plain(prefix) end
    prefix = prefixes[prefix]
    if text:sub(1, #prefix) ~= prefix then return nil end
    return (text:sub(#prefix + 1):gsub("^%s+", ""))
end

local PLACE = 99000000        -- a number no string holds: PLACE + n stands for the string's nth argument
local SIGN = "\2"

-- A client string with its places marked, brought to shape. `name` fills argument `nameArg`.
-- Returns the text and, per number in it, the argument it stands for or the number itself.
local function template(format, name, nameArg)
    local nextArg = 0
    local marked = format:gsub("%%(%d*)(%$?)[%d.]*([%a%%])", function(index, _, kind)
        if kind == "%" then return "%" end
        nextArg = nextArg + 1
        local arg = tonumber(index) or nextArg
        if name and arg == nameArg then return name end
        if kind == "c" then return SIGN end
        return tostring(PLACE + arg)
    end)
    return shape(marked)
end

-- Which of the line's numbers is the `which`th the string asks for, by argument order.
local function position(numbers, which)
    local args = {}
    for i, n in ipairs(numbers) do
        if n > PLACE then args[#args + 1] = { arg = n, at = i } end
    end
    table.sort(args, function(a, b) return a.arg < b.arg end)
    return args[which] and args[which].at
end

-- The numbers the string prints itself ("per 5 sec"), by place.
local function fixed(numbers)
    local out = {}
    for i, n in ipairs(numbers) do
        if n < PLACE then out[i] = n end
    end
    return out
end

local known                    -- shape -> { fixed, gives = { { key, at, sign } }, sources = { [string's name] = { [key] = true } } }

local function add(text, numbers, from, give)
    local entry = known[text]
    if not entry then
        entry = { fixed = fixed(numbers), gives = {}, sources = {} }
        known[text] = entry
    end
    if not give then return end
    entry.sources[from] = entry.sources[from] or {}
    entry.sources[from][give.key] = true
    for _, have in ipairs(entry.gives) do
        if have.key == give.key then return end
    end
    entry.gives[#entry.gives + 1] = give
end

-- Whether two strings write different stats with the same words (German has one word for block chance and
-- block value). The line cannot tell which, so it is left to GetItemStats and, failing that, is reported
-- as not counted.
local function unclear(entry)
    for _, keys in pairs(entry.sources) do
        for _, give in ipairs(entry.gives) do
            if not keys[give.key] then return true end
        end
    end
    return false
end

-- One client string that gives `key`. `sign` is -1 for the strings that take a stat away.
local function learn(key, from, format, sign, which, name)
    local text, numbers = template(format, name, 3)
    local at = position(numbers, which)
    if not at then return end
    if text:find(SIGN, 1, true) then
        add((text:gsub(SIGN, "+")), numbers, from, { key = key, at = at, sign = 1 })
        add((text:gsub(SIGN, "-")), numbers, from, { key = key, at = at, sign = -1 })
    else
        add(text, numbers, from, { key = key, at = at, sign = sign })
    end
end

-- A string by name, and for "..._INCREASE" the "..._DECREASE" beside it.
local function learnNamed(key, name, which)
    -- Match reads what follows "Equip:", and an enchant with the same words has no "Equip:" at all.
    local function words(from)
        local format = global(from)
        return format and (after(format, "ITEM_SPELL_TRIGGER_ONEQUIP") or format)
    end
    local format = words(name)
    if format then learn(key, name, format, 1, which) end
    local less = name:match("^(.*)_INCREASE$")
    -- The healing-and-damage string has "INCREASE" twice, and its mixed forms are left alone.
    local lessFormat = less and which == 1 and not less:find("_INCREASE", 1, true) and words(less .. "_DECREASE")
    if lessFormat then learn(key, less .. "_DECREASE", lessFormat, -1, 1) end
end

local NAME_FIRST = "%3$s %1$c%2$s"        -- as enchants write it: the stat's name, sign, amount

local waiting                  -- { key, spell } for each description the client has not fetched yet

-- A spell's description in place of a string: it holds an amount already, and that is the place.
local function learnSpell(key, spell)
    local words, why = Compat.SpellText(spell)
    if not words then
        if why then waiting[#waiting + 1] = { key = key, spell = spell } end
        return
    end
    local text, numbers = shape(words)
    if #numbers == 1 then add(text, { PLACE + 1 }, "spell " .. spell, { key = key, at = 1, sign = 1 }) end
end

-- "+32 Primary Stat" on a gem is whichever main attribute is yours. The words stand before the colon of the specialization
-- page's string ("Primary Stat: %s"). A language whose gems say it in other words leaves the line not counted.
local RETAIL = { "retail" }
local COLONS = { ":", "：" }    -- glyph: data

-- The words before the first colon of either width. Each is looked for whole: a set in a pattern goes by bytes, and
-- would cut a Korean letter in two. French has an unbreakable space there, of either kind.
local function beforeColon(text)
    local first
    for _, colon in ipairs(COLONS) do
        local at = text:find(colon, 1, true)
        if at and not (first and first < at) then first = at end
    end
    return first and LineText.Plain((text:sub(1, first - 1):gsub(NBSP, " "):gsub(THIN, " ")))
end

local function mainName()
    local heading = Compat.ForClient(RETAIL) and global("SPEC_FRAME_PRIMARY_STAT")
    return heading and beforeColon(LineText.Plain(heading))
end

local function learnMain(key, plus)
    local name = mainName()
    if plus and name and name ~= "" then learn(key, "SPEC_FRAME_PRIMARY_STAT", plus, 1, 1, name) end
end

local function learnSchools(row)
    local single = row.school and global("ITEM_RESIST_SINGLE")
    for _, school in ipairs(single and row.school or {}) do
        local name = global(school)
        if name then learn(row.key, row.school[1], single, 1, 1, name) end
    end
end

local function learnRow(row)
    local plus = global("TOOLTIP_ITEM_STAT_FORMAT")            -- "%c%s %s": sign, amount, the stat's name
    if row.main then learnMain(row.key, plus) end
    for _, stat in ipairs(row.stats) do
        local name = global(stat)
        if plus and name then learn(row.key, stat, plus, 1, 1, name) end
        if name then learn(row.key, stat, NAME_FIRST, 1, 1, name) end
        local sentence = stat:match("^(ITEM_MOD_.*)_SHORT$")
        if sentence then learnNamed(row.key, sentence, 1) end
    end
    for _, line in ipairs(row.lines) do
        if type(line) == "table" then learnNamed(row.key, line[1], line[2]) else learnNamed(row.key, line, 1) end
    end
    for _, spell in ipairs(row.spells or {}) do learnSpell(row.key, spell) end
    learnSchools(row)
end

-- A weapon's extra elemental damage is inside its damage per second already: known, and no stat.
local function learnExtraDamage()
    for school = 1, 7 do
        local name = global("DAMAGE_SCHOOL" .. school)
        local range, single = global("PLUS_DAMAGE_TEMPLATE_WITH_SCHOOL"), global("PLUS_SINGLE_DAMAGE_TEMPLATE_WITH_SCHOOL")
        if name and range then add(template(range, name, 3)) end
        if name and single then add(template(single, name, 2)) end
    end
end

local function judge()
    for _, entry in pairs(known) do entry.unclear = unclear(entry) end
end

local ROWS_A_STEP = 6
local toLearn                  -- the catalog's rows still to learn, the last first; nil before the start, false when done

local function begin()
    known, waiting, toLearn = {}, {}, {}
    for _, list in ipairs({ NS.Catalog.List(), NS.Catalog.Inputs() }) do
        for _, row in ipairs(list) do table.insert(toLearn, 1, row) end
    end
end

local function learnSome(most)
    if toLearn == nil then begin() end
    for _ = 1, math.min(most, #toLearn) do learnRow(table.remove(toLearn)) end
    if toLearn[1] then return false end
    learnExtraDamage()
    judge()
    toLearn = false
    return true
end

local function ready() if toLearn ~= false then learnSome(math.huge) end end

function LineText.Step() return toLearn == false or learnSome(ROWS_A_STEP) end

function LineText.Refresh()
    if toLearn ~= false then
        ready()
    elseif waiting[1] then
        local asked = waiting
        waiting = {}
        for _, one in ipairs(asked) do learnSpell(one.key, one.spell) end
        if #waiting < #asked then judge() end
    end
    return waiting[1] ~= nil
end

-- ── A stat's name ─────────────────────────────────────────────────────────────────────────────

-- "Restores 5 Mana per 5 sec." is regeneration, and says only what comes back.
local SAID_AS = { manaRegen = "mana", healthRegen = "health" }

local names = {}

local function addNames(out, row)
    for _, stat in ipairs(row.stats) do
        local name = global(stat)
        if name then
            name = LineText.Plain(name):lower()
            out[#out + 1] = name
            local base, kind = name:match("^(.-) %((.-)%)$")        -- "hit (spell)", which a sentence calls "spell hit"
            if base then out[#out + 1] = kind .. " " .. base end
        end
    end
end

--- @return table names
function LineText.Names(key)
    local out = names[key]
    if out then return out end
    local row = NS.Catalog.Get(key)
    out = {}
    names[key] = out
    addNames(out, row)
    local main = row.main and mainName()
    if main and main ~= "" then out[#out + 1] = main:lower() end
    if SAID_AS[key] then addNames(out, NS.Catalog.Get(SAID_AS[key])) end
    return out
end

-- ── Reading a line ────────────────────────────────────────────────────────────────────────────

local function lookup(text)
    local at, numbers = shape(text)
    local entry = known[at]
    if not entry or entry.unclear then return nil end
    for i, n in pairs(entry.fixed) do
        if numbers[i] ~= n then return nil end
    end
    local out = {}
    for i, give in ipairs(entry.gives) do out[i] = { give.key, give.sign * numbers[give.at] } end
    return out
end

local TRIGGERS = { equip = "ITEM_SPELL_TRIGGER_ONEQUIP", use = "ITEM_SPELL_TRIGGER_ONUSE", proc = "ITEM_SPELL_TRIGGER_ONPROC" }

--- @return string|nil kind, string|nil rest the words after the trigger
function LineText.Trigger(text)
    text = LineText.Plain(text)
    for kind, name in pairs(TRIGGERS) do
        local rest = after(text, name)
        if rest then return kind, rest end
    end
    return nil
end

-- A Lua pattern for the few strings that hold free text. "|4piece:pieces;" is one word or another.
local patterns = {}
local function pattern(name)
    local format = global(name)
    if not format then return nil end
    if not patterns[format] then
        local p = LineText.Plain(format):gsub("|4.-;", "\1"):gsub("%%%d*%$?s", "\2"):gsub("%%%d*%$?d", "\3")
        p = p:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
        patterns[format] = "^" .. p:gsub("\1", ".-"):gsub("\2", "(.+)"):gsub("\3", "(%%d+)") .. "$"
    end
    return patterns[format]
end

local function capture(text, name)
    local p = pattern(name)
    if p then return LineText.Plain(text):match(p) end
end

-- What stands between two stats: the client's own "%s and %s", and the marks its enchants use in place of a word.
local MARKS = { " & ", "/", ", ", "，", "、" }    -- glyph: data

local function split(text, mark)
    local out, from = {}, 1
    while true do
        local at, to = text:find(mark, from, true)
        out[#out + 1] = LineText.Plain(text:sub(from, (at or 0) - 1))
        if not at then return out end
        from = to + 1
    end
end

local function splitAll(parts, mark)
    local out = {}
    for _, part in ipairs(parts) do
        for _, piece in ipairs(split(part, mark)) do out[#out + 1] = piece end
    end
    return out
end

-- WoW Forever prints a rating as a percentage, enchants included. A bare number beside such a name is another stat a
-- translation calls the same (Korean: "Block Value +15" in the words for block chance).
local FOREVER = { "forever" }
local function doubtful(gives)
    if not Compat.ForClient(FOREVER) then return false end
    for _, give in ipairs(gives) do
        if NS.Catalog.Get(give[1]).rating then return true end
    end
    return false
end

-- Retail's "+41 Agility/Strength" says the amount once. It is given to each: only your main attribute does anything there
-- (modules/Converter.lua), so it cannot count twice.
local function withAmount(part, amount)
    if not amount or part:find("%d") or not Compat.ForClient(RETAIL) then return part end
    return amount .. part
end

-- "Stamina +4 and Armor +32": every part a stat, or nothing.
local function several(text)
    local plainText = LineText.Plain(text)
    local parts = { plainText }
    local joined = global("COVENANT_RENOWN_TOAST_REWARD_COMBINER")
    local word = joined and joined:match("%%%d*%$?s(.+)%%%d*%$?s")
    if word and word:find("%S") then parts = splitAll(parts, word) end
    for _, mark in ipairs(MARKS) do
        if plainText:find(mark, 1, true) then parts = splitAll(parts, mark) end           -- most lines have none
    end
    if #parts < 2 then return nil end
    local out, amount = {}, nil
    for _, part in ipairs(parts) do
        amount = part:match("^[+-][%d.,]+%s+") or amount
        local gives = lookup(withAmount(part, amount))
        if not gives or not gives[1] or doubtful(gives) then return nil end
        for _, give in ipairs(gives) do out[#out + 1] = give end
    end
    return out
end

--- @return table|nil gives
function LineText.Match(text)
    ready()
    local found = lookup(text)
    if found then return found end
    -- The ITEM_MOD_* sentences are written without the trigger, and an enchant's words can be wrapped.
    local kind, rest = LineText.Trigger(text)
    if kind == "equip" then return lookup(rest) end
    local enchant = capture(text, "ENCHANTED_TOOLTIP_LINE")
    if enchant then return lookup(enchant) or several(enchant) end
    return several(text)
end

function LineText.Numbers(text)
    local _, numbers = shape(text)
    return numbers
end

--- Whether an unknown line looks like it adds something: a signed number, or a socket's bonus.
function LineText.LooksLikeStat(text)
    return shape(text):find("[+-]#") ~= nil or capture(text, "ITEM_SOCKET_BONUS") ~= nil
end

function LineText.Set(text)
    local first, second = capture(text, "ITEM_SET_BONUS_GRAY")
    if first then return "inactive", tonumber(first) and second or first end      -- the pieces it needs come first or last
    local words = capture(text, "ITEM_SET_BONUS")
    if words then return "active", words end
    return nil
end

function LineText.SetName(text)
    local name, worn, total = capture(text, "ITEM_SET_NAME")
    if not total then return nil end
    return name, tonumber(worn), tonumber(total)
end

function LineText.Speed(text)
    local word = global("SPEED")
    if not word then return nil end
    text = LineText.Plain(text)
    if text:sub(1, #word) ~= word then return nil end
    return LineText.Numbers(text:sub(#word + 1))[1]
end
