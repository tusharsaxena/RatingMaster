local _, NS = ...
-- modules/LineText.lua — what a tooltip line says, told by the client's own strings.
--
--   LineText.Match(text)   the stats a line gives as { { key, amount }, ... }; an empty list for a line
--                          that is known and gives no stat; nil for a line no client string writes
--   LineText.Numbers(text) the numbers in a line, in order
--   LineText.Plain(text)   the line without color codes and pictures
--   LineText.Trigger(text) "equip" | "use" | "proc" by the line's first words, else nil
--   LineText.Set(text)     "active" or "inactive" for a set bonus line, else nil
--   LineText.SetName(text) name, worn, total off a set's heading line, else nil
--   LineText.Speed(text)   the attack speed off the text at the right of a weapon's damage line, else nil
--
-- A string the client writes a line with ("%c%s Intellect") and the line itself ("+13 Intellect") are both
-- brought to one shape, "+# intellect", so a line is found by one table lookup in any language and no
-- English is typed here. The table is built once, on the first read: strings do not change in a session.

NS.LineText = {}
local LineText = NS.LineText
local Compat = NS.Compat

-- ── One shape for a string and a line ─────────────────────────────────────────────────────────

local NBSP, THIN = "\194\160", "\226\128\175"      -- the two unbreakable spaces, also thousands marks

--- @return string text without color codes, pictures and line breaks
function LineText.Plain(text)
    -- Most lines are plain already, and every question below asks this first.
    if not (text:find("|", 1, true) or text:find("%s%s") or text:find("[\n\t]") or text:find("^%s") or text:find("%s$")) then
        return text
    end
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn.-:", ""):gsub("|r", "")
    text = text:gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|n", " ")
    return (text:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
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
    text = LineText.Plain(text):gsub(NBSP .. "(%d%d%d)", "%1"):gsub(THIN .. "(%d%d%d)", "%1")
    text = text:gsub(NBSP, " "):gsub(THIN, " ")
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
    local format = global(name)
    if format then learn(key, name, format, 1, which) end
    local less = name:match("^(.*)_INCREASE$")
    -- The healing-and-damage string has "INCREASE" twice, and its mixed forms are left alone.
    local lessFormat = less and which == 1 and not less:find("_INCREASE", 1, true) and global(less .. "_DECREASE")
    if lessFormat then learn(key, less .. "_DECREASE", lessFormat, -1, 1) end
end

local function learnRow(row)
    local plus = global("TOOLTIP_ITEM_STAT_FORMAT")            -- "%c%s %s": sign, amount, the stat's name
    for _, stat in ipairs(row.stats) do
        local name = global(stat)
        if plus and name then learn(row.key, stat, plus, 1, 1, name) end
        local sentence = stat:match("^(ITEM_MOD_.*)_SHORT$")
        if sentence then learnNamed(row.key, sentence, 1) end
    end
    for _, line in ipairs(row.lines) do
        if type(line) == "table" then learnNamed(row.key, line[1], line[2]) else learnNamed(row.key, line, 1) end
    end
    local single = row.school and global("ITEM_RESIST_SINGLE")
    for _, school in ipairs(single and row.school or {}) do
        local name = global(school)
        if name then learn(row.key, row.school[1], single, 1, 1, name) end
    end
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

local function build()
    known = {}
    for _, row in ipairs(NS.Catalog.List()) do learnRow(row) end
    for _, row in ipairs(NS.Catalog.Inputs()) do learnRow(row) end
    learnExtraDamage()
    for _, entry in pairs(known) do entry.unclear = unclear(entry) end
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

-- The words after a trigger ("Equip: "), or nil when the line does not start with it.
local function after(text, name)
    local prefix = global(name)
    if not prefix then return nil end
    prefix = LineText.Plain(prefix)
    if text:sub(1, #prefix) ~= prefix then return nil end
    return (text:sub(#prefix + 1):gsub("^%s+", ""))
end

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

--- @return table|nil gives
function LineText.Match(text)
    if not known then build() end
    local found = lookup(text)
    if found then return found end
    -- The ITEM_MOD_* sentences are written without the trigger, and an enchant's words can be wrapped.
    local kind, rest = LineText.Trigger(text)
    if kind == "equip" then return lookup(rest) end
    local enchant = capture(text, "ENCHANTED_TOOLTIP_LINE")
    return enchant and lookup(enchant) or nil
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
    if capture(text, "ITEM_SET_BONUS_GRAY") then return "inactive" end
    if capture(text, "ITEM_SET_BONUS") then return "active" end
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
