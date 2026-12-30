local _, NS = ...
-- modules/UseEffect.lua — what a "Use:" line gives while it is up, and for how much of the time.
--
--   UseEffect.Read(link, text) -> use, more; or nil when the effect is not one of defaults/UseEffects.lua
--     use    { stats = { [catalogKey] = n }, seconds, cooldown, share }, share being the part of the time it is up when
--            it is used as soon as it can be
--     more   whether the line promises more than that under some condition
--   UseEffect.Average(items) -> { [catalogKey] = n } or nil     what the items' effects give together, spread over all the time
--
-- THE AMOUNT is the one number of the line that nothing else explains: the seconds and the numbers the data names are taken
-- out, and the cooldown stands in brackets at the end. So no word of the line is read, whatever the language. If more
-- than one number is left, or the seconds are not there, nothing is known and the line stays not counted.

NS.UseEffect = {}
local UseEffect = NS.UseEffect
local Compat, LineText = NS.Compat, NS.LineText

-- A row of the data, taken apart.
local function parsed(row)
    local seconds, cooldown, keys, rest = row:match("^(%d+) (%d+) (%S+)(.*)$")
    local stats, others = {}, {}
    for key in keys:gmatch("[^,]+") do stats[#stats + 1] = key end
    for n in (rest:match("not (%S+)") or ""):gmatch("%d+") do others[#others + 1] = tonumber(n) end
    return { seconds = tonumber(seconds), cooldown = tonumber(cooldown), stats = stats, others = others,
             more = rest:find("more", 1, true) ~= nil }
end

local function rowOf(link)
    local spell = Compat.UseSpell(link)
    local rows = spell and NS.UseEffects[Compat.ClientKey()]
    return rows and rows[spell] and parsed(rows[spell]) or nil
end

-- One of these numbers taken out; whether it was there.
local function take(numbers, n)
    for i, have in ipairs(numbers) do
        if math.abs(have - n) < 0.001 then
            table.remove(numbers, i)
            return true
        end
    end
    return false
end

-- "(2 Min Cooldown)" at the end, in either kind of brackets.
local function withoutCooldown(text)
    text = LineText.Plain(text):gsub("%s*%([^()]*%)%s*$", "")
    local last, from = nil, 1
    while true do
        local at = text:find("（", from, true)    -- glyph: data
        if not at then break end
        last, from = at, at + 1
    end
    return last and text:sub(1, last - 1) or text
end

local function amountIn(text, row)
    local numbers = LineText.Numbers(withoutCooldown(text))
    local minutes = row.seconds / 60                       -- the client writes a minute and more in minutes
    if not (minutes >= 1 and take(numbers, minutes) or take(numbers, row.seconds) or take(numbers, minutes)) then return nil end
    for _, n in ipairs(row.others) do take(numbers, n) end
    for _, n in ipairs(numbers) do
        if n ~= numbers[1] then return nil end
    end
    return numbers[1]
end

--- @return table|nil use, boolean|nil more
function UseEffect.Read(link, text)
    local row = rowOf(link)
    local amount = row and amountIn(text, row)
    if not amount or amount <= 0 then return nil end
    local stats = {}
    for _, key in ipairs(row.stats) do
        if NS.Catalog.Has(key) then stats[key] = amount end
    end
    if next(stats) == nil then return nil end
    return { stats = stats, seconds = row.seconds, cooldown = row.cooldown, share = row.seconds / row.cooldown }, row.more
end

function UseEffect.Average(items)
    local out
    for _, item in ipairs(items) do
        for key, amount in pairs(item.use and item.use.stats or {}) do
            out = out or {}
            out[key] = (out[key] or 0) + amount * item.use.share
        end
    end
    return out
end
