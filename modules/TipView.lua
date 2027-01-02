local _, NS = ...
-- modules/TipView.lua — an answer (modules/Answer.lua) made into the lines the block draws (spec §6.2, §6.3). It asks the
-- game nothing and touches no tooltip, so the settings' preview can draw sample items with it.
--
--   TipView.Build(answer, opts) -> view, or nil when there is nothing to show
--     opts   { cfg     the profile's `summary`
--              list    StatLists.For's
--              source  the upgrade figure's source ("off" hides the words "Empty slot" with it)
--              detail  whether full detail is on: the "shift" results too, and what was not counted
--              size    the tooltip text's size; 12 by default
--              color   fn(token) -> r, g, b; the skin's by default
--              name    fn(key, words) -> a stat's name in its own color; the words as they are by default }
--     view   { title, badge = { text, token, width }, badgeRoom, lines = { line, ... }, geometry }
--     line   a row of LibKa0s-TooltipBlock-1.0's AppendRoles, and what modules/TipBlock.lua hangs on it:
--              mid = { text, token }    the column between the label and the right side
--              label = { text, token }  a word in the room at the line's left
--              bar = n, barToken        -1 to 1, from the middle line; its share of the stat, never of another one
--   TipView.Wanted(answer, cfg) -> whether the settings give the answer a block at all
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
local BADGE = { char = 6.2, pad = 5, gap = 12 }           -- its words are always size 10 (modules/TipBlock.lua)
local PER_LINE = 40                                     -- letters on one line of Gain and lose
local HEADING = 44                                      -- letters of what it is compared with on one row
local INDENT = "    "
local MOST_UNCOUNTED = 6
local UNCHANGED = L["No change in the stats you show"]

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

local letters = Text.Letters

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

-- Whether a result has anything to say: in a column its total or its change is more than nothing once written. One that
-- is there and stays as it is leaves `run.unchanged` set, whether it is shown or not.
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
    if still then return false end
    run.unchanged = true
    return not run.cfg.hideUnchanged or run.mode == "worn"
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

-- ── The layouts ───────────────────────────────────────────────────────────────────────────────

local LAYOUT = {}

local function label(run, key) return run.name(key, NS.Catalog.Get(key).label) end

-- What the columns are.
local function heading(run, left, mid, right)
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
        local line = add(run, { left = label(run, key) })
        if show == "total" then
            line.right = totalOf(run, key, row)
        elseif both then
            line.right, line.rt, line.mid = rightOf(run, change, run.geometry.mid), tone, { text = totalOf(run, key, row), token = "gtip.value" }
        else
            line.right, line.rt = change, tone
        end
    end
end

function LAYOUT.totals(run, keys)
    for _, key in ipairs(keys) do
        add(run, { left = label(run, key), right = totalOf(run, key, run.columns[1].rows[key]) })
    end
end

function LAYOUT.pair(run, keys)
    local one, two = run.columns[1], run.columns[2]
    heading(run, L["Change against"], Text.Column(one.slot), Text.Column(two.slot))
    for _, key in ipairs(keys) do
        local first, firstTone = changeOf(run, key, one.rows[key])
        local second, secondTone = changeOf(run, key, two.rows[key])
        add(run, { left = label(run, key), right = rightOf(run, second, run.geometry.mid), rt = secondTone,
                   mid = { text = first, token = firstTone } })
    end
end

-- A bar is the change against the larger of the two amounts, so a full one is a stat won or lost whole.
function LAYOUT.bars(run, keys)
    for _, key in ipairs(keys) do
        local row = run.columns[1].rows[key]
        local change, tone, way = changeOf(run, key, row)
        local most = math.max(math.abs(row.total), math.abs(row.total - row.change))
        local share = way ~= 0 and most > 0 and row.change / most or 0
        add(run, { left = label(run, key), right = rightOf(run, change, run.geometry.bar), rt = tone,
                   bar = math.max(-1, math.min(1, share)), barToken = tone })
    end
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
            .. L["%s %s"]:format(Text.Colored(run.color, item.token, item.amount), run.name(item.key, item.word)) .. (items[i + 1] and "," or "")
        length = length + more
    end
end

function LAYOUT.gain(run, keys)
    local gains, losses, others = {}, {}, {}
    for _, key in ipairs(keys) do
        local amount, tone, way = changeOf(run, key, run.columns[1].rows[key])
        local verdict = Text.Verdict(key, way)
        local into = verdict == nil and others or verdict > 0 and gains or verdict < 0 and losses or nil
        if into then into[#into + 1] = { amount = amount, token = tone, key = key, word = Text.Word(key) } end
    end
    group(run, L["Gain"], "rtm.gain", gains)
    group(run, L["Lose"], "rtm.loss", losses)
    group(run, L["Other"], "gtip.muted", others)
    if not (gains[1] or losses[1] or others[1]) then note(run, UNCHANGED) end
end

local function layoutOf(run)
    if run.mode == "worn" then return LAYOUT.totals end
    if run.columns[2] then return LAYOUT.pair end
    return LAYOUT[run.cfg.layout] or LAYOUT.table
end

-- ── "Use:" effects ────────────────────────────────────────────────────────────────────────────
-- On rows of their own, since they are not there all the time: what one gives while it is up, and how much of the time that
-- can be. The upgrade figure counts them spread over all the time (modules/Score.lua).

-- "+66 RAP, +0.62% crit", by your list; nil when it gives nothing you show. `way` is -1 for an effect you would lose.
local function useText(run, use, way)
    local out = {}
    for _, entry in ipairs(run.list) do
        local row = (entry.when == "always" or (entry.when == "shift" and run.detail)) and use.result[entry.key]
        if row then
            local amount, goes = Text.Change(entry.key, row.value * way, run.cfg.decimals)
            if goes ~= 0 then
                out[#out + 1] = L["%s %s"]:format(Text.Colored(run.color, Text.Tone(entry.key, goes), amount),
                    run.name(entry.key, Text.Short(entry.key)))
            end
        end
    end
    return out[1] and table.concat(out, ", ") or nil
end

-- `place` names the slot, when more than one item could come off.
local function useRow(run, use, way, place)
    local text = useText(run, use, way)
    if not text then return end
    run.used = true
    local share = math.max(1, math.floor(use.share * 100 + 0.5)) .. "%"
    local words
    if way > 0 then
        words = L["On use, %s of the time: %s"]:format(share, text)
    elseif place then
        words = L["You lose on use (%s), %s of the time: %s"]:format(place, share, text)
    else
        words = L["You lose on use, %s of the time: %s"]:format(share, text)
    end
    add(run, { role = "note", left = words, lt = "gtip.muted", wrap = true })
end

local function useRows(run)
    local columns = run.columns
    if columns[1].use then useRow(run, columns[1].use, 1) end
    for _, column in ipairs(columns) do
        for _, use in ipairs(column.lost) do useRow(run, use, -1, columns[2] and Text.Column(column.slot)) end
    end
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
    out.width = math.ceil(letters(out.text) * BADGE.char + 2 * BADGE.pad)
    return out
end

-- "vs. Equipped" and the worn item's name. A name that does not fit goes on a row of its own, and one longer than a row
-- wraps, so that none makes the tooltip wide. With the heading off the badge stands on the first row and takes its share.
local function compared(run, head, names)
    local line, used = add(run, { left = head, lt = "gtip.value" }), letters(head)
    local badged = not run.view.title and run.view.badge
    local room = badged and HEADING - letters(badged.text) - 4 or HEADING
    for i, name in ipairs(names) do
        if used + 2 + name.letters > room then
            line = add(run, { left = INDENT .. name.text, lt = "gtip.value", wrap = name.letters > HEADING or nil })
            used, room = #INDENT + name.letters, HEADING
        else
            line.left = line.left .. (i > 1 and ", " or "  ") .. name.text
            used = used + 2 + name.letters
        end
    end
end

local function against(run, comparison)
    local head, names = Text.Against(comparison, run.color)
    if names then compared(run, head, names) else note(run, head) end
    for _, one in ipairs(comparison.notes) do
        -- Which weapon the damage is measured against is fine print; a hand left empty is not.
        if run.detail or one ~= "weaponAgainstMainHand" then note(run, Text.Note(one)) end
    end
end

-- Whether there is anything to say about this item at all, whatever the settings show.
local function worthwhile(run, comparison)
    if run.keys[1] or run.view.badge or run.item.use then return true end
    for _, column in ipairs(run.columns) do
        if column.lost[1] then return true end
    end
    return next(comparison.columns[1].rows) ~= nil or run.item.uncounted[1] ~= nil
end

local function asItIs(_, words) return words end

local function newRun(answer, opts)
    local cfg, geometry = opts.cfg, geometryAt(opts.size or BASE)
    local run = { cfg = cfg, list = opts.list, detail = opts.detail == true, item = answer.item,
                  mode = answer.comparison.mode, columns = answer.comparison.columns,
                  geometry = geometry, color = opts.color or NS.SkinColor, name = opts.name or asItIs, lines = {} }
    run.view = { title = cfg.heading and NS.Constants.BRAND_SHORT or nil, lines = run.lines, geometry = geometry,
                 badge = badge(run, answer.comparison, opts.source) }
    if run.view.badge then run.view.badgeRoom = blank(run.view.badge.width + BADGE.gap) end
    return run
end

local function body(run, comparison)
    against(run, comparison)
    if run.keys[1] then
        layoutOf(run)(run, run.keys)
    end
    useRows(run)
    if not (run.keys[1] or run.used) then note(run, run.unchanged and UNCHANGED or L["None of the stats you show is on these items"]) end
    uncounted(run)
    if run.estimated then note(run, L["~ worked out from a published formula, not by the game"]) end
end

--- Whether these settings (the profile's `summary`) give the answer a block.
function TipView.Wanted(answer, cfg)
    local comparison = answer.comparison
    return cfg.enabled and comparison ~= nil and (comparison.mode ~= "worn" or cfg.worn)
end

--- @return table|nil view
function TipView.Build(answer, opts)
    if not TipView.Wanted(answer, opts.cfg) then return nil end
    local comparison = answer.comparison
    local run = newRun(answer, opts)
    run.keys = chosen(run)
    if not worthwhile(run, comparison) then return nil end
    body(run, comparison)
    if not run.view.title and run.view.badge then run.lines[1].right = run.view.badgeRoom end
    return run.view
end
