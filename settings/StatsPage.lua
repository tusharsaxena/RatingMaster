local _, NS = ...
-- settings/StatsPage.lua — the Stats page: whose list it is, the way back to the automatic one, and the list itself, a
-- handle to drag a stat to another place, its name, where it comes from, and *Always*, *With Shift* or *Never*.
--
--   StatsPage.Render(ctx)              the page's body
--   StatsPage.Move(build, from, to)    a stat to another place; StatsPage.SetWhen(build, i, when) when it shows
--   StatsPage.AskReset(build)          back to the automatic list, after a question
--   StatsPage.Shown(), .List(), .Show(build)   the build on the page, the drag list, and another build: for the suites
--
-- A LIST is defaults/StatLists.lua's. The first edit makes it yours: the whole list goes into `stats.lists`, a new table
-- each time, which is how the tooltip knows. Going back takes it out again, so the build has the automatic list of
-- whatever version it runs, or keeps `false` where the class's own would come through (StatLists.None).
--
-- THE ROWS are real frames of LibKa0s-Widgets-1.0's drag list, made once a session on a host this file owns, the first
-- ones at once and the rest a few a frame. Each render puts the host on a fresh placeholder, and the placeholder's
-- release takes it off again (options-ui-§19). A drag in flight ends as a render begins.

NS.StatsPage = {}
local StatsPage = NS.StatsPage
local H, L, Builds = NS.Helpers, NS.L, NS.Builds

local PATH = "stats.lists"
local ROW_H, GAP, FIRST_ROWS = 32, 2, 16
local NAME_X, HINT_X, MENU_W, MENU_X = 6, 190, 130, 8
local PANEL = { panel = true }
local WHENS = { "always", "shift", "never" }
local WITH = { shift = L["With Shift"], ctrl = L["With Ctrl"], alt = L["With Alt"], always = L["In full detail"] }

local picker = Builds.Picker()
local page          -- { host, list, rows }: the session's one list
local shown         -- the build on the page
local drawnOn       -- the page it was last drawn on
local entries = {}  -- its list, read again before each paint

local function stored()
    local lists = NS.GetSetting(PATH)
    return type(lists) == "table" and lists or {}
end

-- ── Editing ───────────────────────────────────────────────────────────────────────────────────

-- The list of `build` replaced, or taken out with nil: the automatic one then, whatever the class alone has.
local function write(build, list)
    local out = {}
    for key, have in pairs(stored()) do out[key] = have end
    if list == nil then list = NS.StatLists.None(out, build.ctx) end
    out[build.key] = list
    local ok = NS.SetByPath(PATH, out) == true
    H.RefreshScalars()
    return ok
end

-- A copy of the list as it is now, each entry its own table.
local function copyOf(build)
    local out = {}
    for i, entry in ipairs(NS.StatLists.For(build.ctx)) do out[i] = { key = entry.key, when = entry.when } end
    return out
end

function StatsPage.Move(build, from, to)
    local list = copyOf(build)
    if from == to or not (list[from] and list[to]) then return false end
    table.insert(list, to, table.remove(list, from))
    return write(build, list)
end

function StatsPage.SetWhen(build, i, when)
    local list = copyOf(build)
    if not list[i] or list[i].when == when then return false end
    list[i].when = when
    return write(build, list)
end

local askReset = Builds.Question("RATINGMASTER_STATS_RESET", "stats",
    L["Go back to the automatic list for %s?%s"],
    function(build)
        write(build, nil)
        H.RefreshPanel(drawnOn, true)        -- the class alone is no choice any more, so the page may be another build's
    end)
function StatsPage.AskReset(build) askReset(build.name, build, Builds.Loses(stored(), build)) end

-- ── Where a stat comes from ───────────────────────────────────────────────────────────────────

local AGI, STR_AGI, SPIRIT = L["From Agility"], L["From Strength and Agility"], L["From Spirit"]
local FOREVER = {
    health = L["From Stamina"], mana = L["From Intellect"], manaRegenResting = SPIRIT, healthRegen = SPIRIT, armor = AGI,
    attackPower = STR_AGI, rangedAttackPower = AGI, crit = L["From rating and Agility"],
    rangedCrit = L["From rating and Agility"], spellCrit = L["From rating and Intellect"], dodge = L["From rating and Agility"],
    blockValue = L["From Strength"], spellDamage = L["All schools"],
}
local RETAIL = { health = L["From Stamina"], attackPower = L["From your main attribute"] }

local function hintOf(key)
    local own = (shown.ctx.formulas and FOREVER or RETAIL)[key]
    return own or NS.Catalog.Get(key).rating and L["From rating"] or ""
end

-- ── The list ──────────────────────────────────────────────────────────────────────────────────

-- A row's menu says the key that brings full detail, which is a setting of its own.
local function fillMenu(row, detail)
    if row.detail == detail then return end
    row.detail = detail
    row.menu:SetList({ always = L["Always"], shift = WITH[detail] or WITH.shift, never = L["Never"] }, WHENS)
end

local function makeRow(row)
    local gutter = NS.ReorderGutter() + NAME_X
    row.name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    row.hint = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    for _, fs in ipairs({ row.name, row.hint }) do
        fs:SetJustifyH("LEFT")
        fs:SetWordWrap(false)
    end
    row.name:SetPoint("LEFT", row, "LEFT", gutter, 0)
    row.name:SetWidth(HINT_X - NAME_X)
    row.hint:SetPoint("LEFT", row, "LEFT", gutter + HINT_X, 0)
    row.hint:SetPoint("RIGHT", row, "RIGHT", -(MENU_W + 2 * MENU_X), 0)

    local menu = H.AceGUI:Create("Dropdown")
    NS.SkinPaintAce(menu)
    menu:SetLabel("")
    menu.frame:SetParent(row)
    menu.frame:ClearAllPoints()
    menu.frame:SetPoint("RIGHT", row, "RIGHT", -MENU_X, 0)
    menu:SetWidth(MENU_W)
    menu.frame:Show()
    menu:SetCallback("OnValueChanged", function(_, _, when)
        if row.at then StatsPage.SetWhen(shown, row.at, when) end
    end)
    row.menu = menu
    page.rows[#page.rows + 1] = row
end

local function bindRow(row, i)
    local entry = entries[i]
    local dim = entry.when == "never"
    row.at = i
    row.name:SetText(NS.Catalog.Get(entry.key).label)
    row.hint:SetText(hintOf(entry.key))
    NS.Skin.Text(row.name, dim and "text.disabled" or "text.body", PANEL)
    NS.Skin.Text(row.hint, dim and "text.disabled" or "text.muted", PANEL)
    fillMenu(row, NS.GetSetting("summary.detail"))
    row.menu:SetValue(entry.when)
    return { draggable = true, dimmed = dim, ghostText = NS.Catalog.Get(entry.key).label }
end

local function paint()
    if not (page and page.list and shown and page.host:IsShown()) then return end
    entries = NS.StatLists.For(shown.ctx)
    page.list:Refresh()
end

local function listOn(ctx)
    if page then return page end
    page = { host = CreateFrame("Frame", nil, ctx.panel), rows = {} }
    page.list = NS.MakeReorderPool(page.host, {
        stride = ROW_H, gap = GAP, firstRows = FIRST_ROWS, step = true,
        handleIcon = NS.Icon("move"), handleTooltip = L["Drag to change the order"],
        count = function() return #entries end, create = makeRow, bind = bindRow,
        onMove = function(from, to) if not StatsPage.Move(shown, from, to) then paint() end end,
    })
    return page
end

local function drawList(ctx)
    local scroll = H.EnsureScroll(ctx)
    if not scroll then return end
    entries = NS.StatLists.For(shown.ctx)
    local box = H.AceGUI:Create("SimpleGroup")
    box:SetLayout(nil)
    box:SetFullWidth(true)
    box:SetHeight(#entries * (ROW_H + GAP) + GAP)
    scroll:AddChild(box)
    local host = listOn(ctx).host
    host:SetParent(box.frame)
    host:ClearAllPoints()
    host:SetAllPoints(box.frame)
    host:Show()
    NS.SkinOnRelease(box, function(w)
        if host:GetParent() ~= w.frame then return end       -- a later render has it
        host:Hide()
        host:SetParent(ctx.panel)
        host:ClearAllPoints()
    end)
    ctx.refreshers[#ctx.refreshers + 1] = paint
    paint()
end

--- End a drag in flight: before the page is drawn again.
function StatsPage.Cancel() if page and page.list then page.list:Cancel() end end

--- @param ctx table
function StatsPage.Render(ctx)
    drawnOn = ctx
    shown = picker:Get(stored())
    H.TextRow(ctx, L["Drag a stat by its handle to move it, and choose when it shows. Always is every tooltip, Never is none. The one between them waits for full detail, set under Summary > General. The list counts for the summary and for the item's own lines."],
        { gapBelow = true })
    Builds.Row(ctx, {
        picker = picker, stored = stored, shown = StatsPage.Shown, press = StatsPage.AskReset,
        label = L["Stats for"],
        desc = L["Whose list this is. Yours is chosen for you, and the tooltip uses it. Another one waits until you play it."],
        button = L["Back to the automatic list\226\128\166"],
        buttonDesc = L["Drop your own order and choices for this build. The automatic list goes by class and talents, and may get better with a new version. Asks first."],
    })
    drawList(ctx)
end

function StatsPage.Shown() return shown or picker:Get(stored()) end
function StatsPage.List() return page and page.list end
function StatsPage.Show(build) picker:Set(build.key) shown = build paint() end

-- A skin switch: the rows are held for the session, so no render paints them.
NS.SkinPaint(StatsPage, function()
    for _, row in ipairs(page and page.rows or {}) do NS.SkinPaintAce(row.menu) end
    paint()
end)
