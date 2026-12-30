local _, NS = ...
-- modules/TipView.lua — an answer (modules/Answer.lua) made into the lines the block draws (spec §6.2, §6.3). It asks the
-- game nothing and touches no tooltip, so the settings' preview can draw sample items with it.
--
--   TipView.Build(answer, opts) -> view, or nil when there is nothing to show
--     opts   { cfg     the profile's `summary`
--              list    StatLists.For's
--              ctx     Context.Get()'s, for what your talents raise
--              source  the upgrade figure's source ("off" hides the words "Empty slot" with it)
--              detail  whether full detail is on: the "shift" results, their sources and what was not counted
--              size    the tooltip text's size; 12 by default
--              color   fn(token) -> r, g, b; the skin's by default }
--     view   { title, badge = { text, token, width }, badgeRoom, lines = { line, ... }, geometry }
--     line   a row of LibKa0s-TooltipBlock-1.0's AppendRoles, and what modules/TipBlock.lua hangs on it:
--              mid = { text, token }    the column between the label and the right side
--              label = { text, token }  a word in the room at the line's left
--              bar = n, barToken        -1 to 1, from the middle line; its share of the stat, never of another one
--
-- ROOM. The library's rows have two sides. Whatever hangs between them has a fixed width, and the line keeps it free
-- with a see-through picture, so nothing measures the tooltip (its width can be secret).

NS.TipView = {}
local TipView = NS.TipView
local Text = NS.TipText
local L = NS.L

local BASE = 12                                         -- the text size the widths below are for
local GEOMETRY = { change = 66, mid = 72, bar = 120, label = 44, gap = 12 }
local CHAR = 5                                          -- a figure takes no less than this
local BADGE = { char = 6.6, pad = 8, gap = 12 }
local PER_LINE = 40                                     -- letters on one line of Gain and lose
local INDENT = "    "
local MOST_UNCOUNTED = 6
local FOOT = { talents = L["%s, with your talents"], race = L["%s, with your race's trait"] }

-- ── Room ──────────────────────────────────────────────────────────────────────────────────────

local blanks = {}

-- The see-through corner of one of the library's icons, stretched.
local function blank(width)
    width = math.max(0, math.ceil(width))
    if width == 0 then return "" end
    if not blanks[width] then
        local path = NS.Icon("clear")
        blanks[width] = path and ("|T%s:1:%d:0:0:64:64:0:1:0:1|t"):format(path, width) or (" "):rep(math.ceil(width / 4))
    end
    return blanks[width]
end

local function letters(text) return select(2, text:gsub("[^\128-\191]", "")) end

local function geometryAt(size)
    local scale, out = size / BASE, { scale = size / BASE }
    for key, width in pairs(GEOMETRY) do out[key] = math.floor(width * scale + 0.5) end
    return out
end

-- The right side `text` with `width` kept free before the column it ends.
local function rightOf(run, text, width)
    local taken = math.floor(letters(text) * CHAR * run.geometry.scale)
    return blank(run.geometry.gap + width + run.geometry.change - taken) .. text
end

local function add(run, line)
    line.role = line.role or "row"
    run.lines[#run.lines + 1] = line
    return line
end

local function note(run, text, token) add(run, { role = "note", left = text, lt = token or "gtip.muted" }) end

-- ── The figures ───────────────────────────────────────────────────────────────────────────────

-- "~" before a figure from a published formula, and the footnote it asks for.
local function marked(run, text, row)
    if not (row.estimate and run.cfg.estimates) then return text end
    run.estimated = true
    return "~" .. text
end

local function totalOf(run, key, row)
    return marked(run, (Text.Total(key, row.total, run.cfg.decimals)), row)
end

-- The text of a column's change, its color and which way it goes.
local function changeOf(run, key, row)
    if not row then return Text.Total(key, 0, run.cfg.decimals), "gtip.value", 0 end
    local text, way = Text.Change(key, row.change or 0, run.cfg.decimals)
    return marked(run, text, row), Text.Tone(key, way), way
end

-- Whether a result has anything to say: in a column its total or its change is more than nothing once written.
local function speaks(run, key)
    local still = true
    for _, column in ipairs(run.columns) do
        local row = column.rows[key]
        if row then
            local _, way = Text.Change(key, row.change or 0, run.cfg.decimals)
            local _, nothing = Text.Total(key, row.total, run.cfg.decimals)
            if way ~= 0 then return true end
            still = still and nothing
        end
    end
    return not still and not (run.cfg.hideUnchanged and run.mode ~= "worn")
end

-- The results to show, in your order.
local function chosen(run)
    local out = {}
    for _, entry in ipairs(run.list) do
        local now = entry.when == "always" or (entry.when == "shift" and run.detail)
        if now and speaks(run, entry.key) then out[#out + 1] = entry.key end
    end
    return out
end

-- ── Where a result comes from ─────────────────────────────────────────────────────────────────

-- The parts of a result, those of one stat of the item as one.
local function partsOf(result)
    local parts, byKey = {}, {}
    for _, from in ipairs(result.from) do
        local part = byKey[from.key]
        if not part then
            part = { key = from.key, amount = from.amount, value = 0 }
            byKey[from.key], parts[#parts + 1] = part, part
        end
        part.value = part.value + from.value
        part.talent = part.talent or from.spell ~= nil
    end
    table.sort(parts, function(a, b)
        if a.value ~= b.value then return a.value > b.value end
        return a.key < b.key
    end)
    return parts
end

local function partText(key, part)
    local row, amount = NS.Catalog.Get(part.key), Text.Plain(part.amount)
    if row.unit == "percent" then return L["%s%% on the item"]:format(amount) end
    if row.unit == "skill" then return L["%s on the item"]:format(amount) end
    if part.key == key and row.rating then
        return L["%s rating, %s for each 1%%"]:format(amount, Text.Plain(part.amount / part.value))
    end
    return L["%s %s"]:format(amount, row.label)
end

-- What helped a part along: your talents, your race's trait, or nothing this addon knows of.
local function helped(run, key, part)
    local by = run.ctx.talents.by
    local whole = key == "armor" and part.key == "armor" and by.itemArmor or by[key]
    if part.talent or by[part.key] == "talents" or whole == "talents" then return "talents" end
    return (by[part.key] or whole) and "race" or nil
end

-- "13 Intellect, with your talents", or nil where the item says as much itself.
local function sourceOf(run, key, result)
    local parts, out = partsOf(result), {}
    for i, part in ipairs(parts) do
        local by = helped(run, key, part)
        local same = part.key == key and not NS.Catalog.Get(key).rating
        if same and not by and not parts[2] then return nil end
        out[i] = by and FOOT[by]:format(partText(key, part)) or partText(key, part)
    end
    return table.concat(out, " + ")
end

local function source(run, key, name)
    local result = run.detail and run.result[key]
    local text = result and result.value ~= 0 and sourceOf(run, key, result)
    if text then note(run, INDENT .. (name and L["%s: %s"]:format(name, text) or text)) end
end

-- ── The layouts ───────────────────────────────────────────────────────────────────────────────

local LAYOUT = {}

local function label(key) return NS.Catalog.Get(key).label end

-- What the columns are. Full detail leaves it out, unless full detail is all you ever see.
local function heading(run, left, mid, right)
    if run.detail and run.cfg.detail ~= "always" and run.mode ~= "pair" then return end
    add(run, { left = left, lt = "gtip.muted", rt = "gtip.muted", right = mid and rightOf(run, right, run.geometry.mid) or right,
               mid = mid and { text = mid, token = "gtip.muted" } or nil })
end

function LAYOUT.table(run, keys)
    local show = run.cfg.show
    local both = show ~= "change" and show ~= "total"
    heading(run, L["Stat"], both and L["This item"] or nil, show == "total" and L["This item"] or L["Change"])
    for _, key in ipairs(keys) do
        local row = run.columns[1].rows[key]
        local change, tone = changeOf(run, key, row)
        local line = add(run, { left = label(key) })
        if show == "total" then
            line.right = totalOf(run, key, row)
        elseif both then
            line.right, line.rt, line.mid = rightOf(run, change, run.geometry.mid), tone, { text = totalOf(run, key, row), token = "gtip.value" }
        else
            line.right, line.rt = change, tone
        end
        source(run, key)
    end
end

function LAYOUT.totals(run, keys)
    for _, key in ipairs(keys) do
        add(run, { left = label(key), right = totalOf(run, key, run.columns[1].rows[key]) })
        source(run, key)
    end
end

function LAYOUT.pair(run, keys)
    local one, two = run.columns[1], run.columns[2]
    heading(run, L["Change against"], Text.Column(one.slot), Text.Column(two.slot))
    for _, key in ipairs(keys) do
        local first, firstTone = changeOf(run, key, one.rows[key])
        local second, secondTone = changeOf(run, key, two.rows[key])
        add(run, { left = label(key), right = rightOf(run, second, run.geometry.mid), rt = secondTone,
                   mid = { text = first, token = firstTone } })
        source(run, key)
    end
end

-- A bar is the change against the larger of the two amounts, so a full one is a stat won or lost whole.
function LAYOUT.bars(run, keys)
    for _, key in ipairs(keys) do
        local row = run.columns[1].rows[key]
        local change, tone, way = changeOf(run, key, row)
        local most = math.max(math.abs(row.total), math.abs(row.total - row.change))
        local share = way ~= 0 and most > 0 and row.change / most or 0
        add(run, { left = label(key), right = rightOf(run, change, run.geometry.bar), rt = tone,
                   bar = math.max(-1, math.min(1, share)), barToken = tone })
        source(run, key)
    end
end

-- `text` in the color of a token, as a part of a line.
local function colored(run, token, text)
    local r, g, b = run.color(token)
    if type(r) ~= "number" then return text end
    local function hex(v) return math.floor(v * 255 + 0.5) end
    return ("|cff%02x%02x%02x%s|r"):format(hex(r), hex(g), hex(b), text)
end

-- One group of changes, broken where a line is full; its word stands in the room at the left of the first.
local function group(run, word, token, items)
    local line, length
    for i, item in ipairs(items) do
        local more = letters(item.amount) + 1 + letters(item.word) + 2
        if not line or length + more > PER_LINE then
            line = add(run, { left = blank(run.geometry.label), label = not line and { text = word, token = token } or nil })
            length = 0
        end
        line.left = line.left .. (length > 0 and " " or "")
            .. L["%s %s"]:format(colored(run, item.token, item.amount), item.word) .. (items[i + 1] and "," or "")
        length = length + more
    end
end

function LAYOUT.gain(run, keys)
    local gains, losses, others = {}, {}, {}
    for _, key in ipairs(keys) do
        local amount, tone, way = changeOf(run, key, run.columns[1].rows[key])
        local verdict = Text.Verdict(key, way)
        local into = verdict == nil and others or verdict > 0 and gains or verdict < 0 and losses or nil
        if into then into[#into + 1] = { amount = amount, token = tone, word = Text.Word(key) } end
    end
    group(run, L["Gain"], "rtm.gain", gains)
    group(run, L["Lose"], "rtm.loss", losses)
    group(run, L["Other"], "gtip.muted", others)
    if not (gains[1] or losses[1] or others[1]) then note(run, L["Nothing changes"]) end
    for _, key in ipairs(keys) do source(run, key, label(key)) end
end

local function layoutOf(run)
    if run.mode == "worn" then return LAYOUT.totals end
    if run.columns[2] then return LAYOUT.pair end
    return LAYOUT[run.cfg.layout] or LAYOUT.table
end

-- ── Not counted ───────────────────────────────────────────────────────────────────────────────

-- Set bonuses the swap would lose. With two places to put it, one that only one of them loses is a maybe.
local function brokenSets(run, out)
    local seen, order = {}, {}
    for _, column in ipairs(run.columns) do
        for _, bonus in ipairs(column.broken) do
            if not seen[bonus.text] then
                seen[bonus.text] = { text = bonus.text, times = 0, sure = true }
                order[#order + 1] = seen[bonus.text]
            end
            local have = seen[bonus.text]
            have.times, have.sure = have.times + 1, have.sure and bonus.sure
        end
    end
    for _, bonus in ipairs(order) do
        local sure = bonus.sure and bonus.times == #run.columns
        out[#out + 1] = (sure and L["You would lose: %s"] or L["You may lose: %s"]):format(bonus.text)
    end
end

local function uncountedOf(run)
    local out, item, set = {}, run.item, false
    brokenSets(run, out)
    for _, one in ipairs(item.uncounted) do
        if one.kind ~= "set" or not item.set then
            out[#out + 1] = one.text
        elseif not set then
            set = true
            out[#out + 1] = L["Set bonus: you wear %d of %d pieces"]:format(item.set.worn or 0, item.set.total or 0)
        end
    end
    return out
end

local function uncounted(run)
    local list = run.detail and run.cfg.uncounted and uncountedOf(run) or {}
    if not list[1] then return end
    add(run, { left = L["Not counted"], lt = "gtip.title" })
    for i = 1, math.min(#list, MOST_UNCOUNTED) do
        add(run, { role = "note", left = INDENT .. list[i], lt = "gtip.muted", wrap = true })
    end
    if #list > MOST_UNCOUNTED then note(run, INDENT .. L["and %d more"]:format(#list - MOST_UNCOUNTED)) end
end

-- ── The whole ─────────────────────────────────────────────────────────────────────────────────

local function badge(run, comparison, chosenSource)
    local out = run.cfg.badge and Text.Badge(comparison, chosenSource)
    if not out then return nil end
    out.width = math.ceil((letters(out.text) * BADGE.char + 2 * BADGE.pad) * run.geometry.scale)
    return out
end

local function against(run, comparison)
    local text = Text.Against(comparison)
    note(run, run.detail and L["%s, full detail"]:format(text) or text)
    for _, one in ipairs(comparison.notes) do
        -- Which weapon the damage is measured against is fine print; a hand left empty is not.
        if run.detail or one ~= "weaponAgainstMainHand" then note(run, Text.Note(one)) end
    end
end

-- Whether there is anything to say about this item at all, whatever the settings show.
local function worthwhile(run, comparison)
    if run.keys[1] or run.view.badge then return true end
    return next(comparison.columns[1].rows) ~= nil or run.item.uncounted[1] ~= nil
end

local function newRun(answer, opts)
    local cfg, geometry = opts.cfg, geometryAt(opts.size or BASE)
    local run = { cfg = cfg, list = opts.list, ctx = opts.ctx, detail = opts.detail == true, item = answer.item,
                  result = answer.result, mode = answer.comparison.mode, columns = answer.comparison.columns,
                  geometry = geometry, color = opts.color or NS.SkinColor, lines = {} }
    run.view = { title = cfg.heading and NS.Constants.BRAND_SHORT or nil, lines = run.lines, geometry = geometry,
                 badge = badge(run, answer.comparison, opts.source) }
    if run.view.badge then run.view.badgeRoom = blank(run.view.badge.width + BADGE.gap * geometry.scale) end
    return run
end

local function body(run, comparison)
    against(run, comparison)
    if run.keys[1] then layoutOf(run)(run, run.keys) else note(run, L["None of the stats you show is on these items"]) end
    uncounted(run)
    if run.estimated then note(run, L["~ worked out from a published formula, not by the game"]) end
end

--- @return table|nil view
function TipView.Build(answer, opts)
    local comparison = answer.comparison
    if not comparison or (comparison.mode == "worn" and not opts.cfg.worn) then return nil end
    local run = newRun(answer, opts)
    run.keys = chosen(run)
    if not worthwhile(run, comparison) then return nil end
    body(run, comparison)
    if not run.view.title and run.view.badge then run.lines[1].right = run.view.badgeRoom end
    return run.view
end
