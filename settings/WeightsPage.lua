local _, NS = ...
-- settings/WeightsPage.lua — the body of the Upgrade figure page: the line that says where the figure comes from right now,
-- and the My weights tab, one slider for each stat your class can use and a box for a Pawn string.
--
--   WeightsPage.Status(ctx)                   the General tab's line
--   WeightsPage.Render(ctx)                   the My weights tab
--   WeightsPage.Get(build, key), .Set(build, key, n)   one weight; 0 is none
--   WeightsPage.Import(build, text)           a Pawn string in place of the build's weights, and the chat line about it
--   WeightsPage.Sections(build)               what is offered, { { label, keys = { { key, label }, ... } }, ... }
--   WeightsPage.Idle()                        whether the weights do nothing just now
--
-- The weights are written whole, a new table each time, which is how the tooltip knows. What a weight counts for is in
-- modules/Score.lua.

NS.WeightsPage = {}
local WeightsPage = NS.WeightsPage
local H, L, Builds = NS.Helpers, NS.L, NS.Builds

local PATH = "upgrade.weights"
local LOW, HIGH, STEP = -5, 20, 0.05

local picker = Builds.Picker()
local shown                -- the build on the page
local drawnOn              -- the page it was last drawn on

local function stored()
    local weights = NS.GetSetting(PATH)
    return type(weights) == "table" and weights or {}
end

local function weightsOf(build)
    return NS.StatLists.Yours(stored(), build.ctx) or {}
end

function WeightsPage.Idle()
    local source = NS.GetSetting("upgrade.source")
    return source == "pawn" or source == "off"
end

-- ── Editing ───────────────────────────────────────────────────────────────────────────────────

local function write(build, weights)
    local out = {}
    for key, have in pairs(stored()) do out[key] = have end
    if weights and next(weights) == nil then weights = nil end
    if weights == nil then weights = NS.StatLists.None(out, build.ctx) end
    out[build.key] = weights
    return NS.SetByPath(PATH, out) == true
end

function WeightsPage.Get(build, key)
    local n = weightsOf(build)[key]
    return type(n) == "number" and n or 0
end

function WeightsPage.Set(build, key, n)
    local own = {}
    for have, weight in pairs(weightsOf(build)) do own[have] = weight end
    own[key] = n ~= 0 and n or nil
    return write(build, own)
end

local WHY = {
    empty = L["Paste a Pawn string first."],
    format = L["That is not a Pawn string. It looks like ( Pawn: v1: \"name\": Intellect=1, ... )."],
    noStats = L["That Pawn string has no stat that counts for this build, so nothing changed."],
}

-- A main attribute that does nothing for the build has no slider, so an import does not keep a weight for it.
local function dropIdle(weights, build, skipped)
    for _, row in ipairs(NS.Catalog.List()) do
        if weights[row.key] and not NS.StatLists.Counts(row.key, build.ctx) then
            weights[row.key] = nil
            skipped[#skipped + 1] = row.label
        end
    end
    return next(weights) ~= nil
end

function WeightsPage.Import(build, text)
    local out, got = NS.Score.ImportInto(stored(), build.key, text)
    if out and not dropIdle(out[build.key], build, got.skipped) then out, got = nil, "noStats" end
    if not out then
        NS.Print(WHY[got] or WHY.format)
        return false
    end
    if NS.SetByPath(PATH, out) ~= true then return false end
    NS.Print(L["Weights for %s now come from the Pawn scale %s."]:format(build.name, got.name))
    if got.skipped[1] then NS.Print(L["Left out: %s."]:format(table.concat(got.skipped, ", "))) end
    return true
end

local askClear = Builds.Question("RATINGMASTER_WEIGHTS_CLEAR", "upgrade",
    L["Set every weight for %s back to 0?%s"],
    function(build)
        write(build, nil)
        H.RefreshPanel(drawnOn, true)        -- the class alone is no choice any more, so the page may be another build's
    end)

-- ── What is offered ───────────────────────────────────────────────────────────────────────────

local WEAPON = { weaponSkill = true, weaponDps = true, meleeDps = true, rangedDps = true, weaponSpeed = true }
local SHARES = { meleeDps = "weaponDps", rangedDps = "weaponDps" }     -- these two are no result of their own

function WeightsPage.Sections(build)
    local useful, by, order = {}, {}, {}
    for _, entry in ipairs(NS.StatLists.Default(build.ctx)) do useful[entry.key] = entry.when ~= "never" end
    local own = weightsOf(build)
    for _, group in ipairs(NS.Catalog.GROUPS) do
        by[group] = { label = NS.Catalog.GROUP_LABEL[group], keys = {} }
        order[#order + 1] = by[group]
        if group == "physical" then
            by.weapon = { label = L["Weapons"], keys = {} }
            order[#order + 1] = by.weapon
        end
    end
    for _, one in ipairs(NS.Score.Keys()) do
        if NS.StatLists.Counts(one.key, build.ctx) and (useful[SHARES[one.key] or one.key] or own[one.key]) then
            local row = NS.Catalog.Get(one.key)
            local into = WEAPON[one.key] and by.weapon or by[row.group]
            into.keys[#into.keys + 1] = one
        end
    end
    local out = {}
    for _, section in ipairs(order) do if section.keys[1] then out[#out + 1] = section end end
    return out
end

-- ── The page ──────────────────────────────────────────────────────────────────────────────────

local function statusText()
    local source, own = NS.GetSetting("upgrade.source"), Builds.Own()
    local pawn, mine = NS.Compat.PawnLoaded(), NS.StatLists.Yours(stored(), own.ctx) ~= nil
    if source == "off" then return L["The summary has no figure."] end
    if source == "pawn" then return pawn and L["Right now: Pawn."] or L["Right now: no figure, because Pawn is not on."] end
    if source == "auto" and pawn then return L["Right now: Pawn. Where it has no scale for you, your own weights."] end
    if mine then return L["Right now: your own weights for %s."]:format(own.name) end
    return L["Right now: no figure. Set a few weights for %s on the My weights tab."]:format(own.name)
end

function WeightsPage.Status(ctx)
    local line = H.TextRow(ctx, statusText())
    if line then ctx.refreshers[#ctx.refreshers + 1] = function() line:SetText(statusText()) end end
end

-- What one weight has to say about the others: an item's plain stats count for more than one. On Retail that is
-- attack power alone, and only a hunter has the ranged kind.
local function hint(build, sections)
    if build.ctx.formulas then
        return L["Weights add up. Plain attack power also counts as ranged, plain hit and crit also count for ranged attacks and spells, and plain haste also for spells. An item with one of them gets every weight it counts for."]
    end
    for _, section in ipairs(sections) do
        for _, one in ipairs(section.keys) do
            if one.key == "rangedAttackPower" then
                return L["Weights add up. Plain attack power also counts as ranged attack power, so an item with it gets both weights."]
            end
        end
    end
end

local function slider(build, one)
    local now, row = WeightsPage.Get(build, one.key), NS.Catalog.Get(one.key)
    return {
        type = "number", label = one.label, disabledIf = WeightsPage.Idle, step = STEP, default = 0,
        min = math.min(LOW, math.floor(now)), max = math.max(HIGH, math.ceil(now)),      -- an imported one past an end still shows
        tooltip = row and row.rating and L["What one point of its rating is worth to you, not one percent. 0 leaves it out. Default: 0. Needs Source set to Automatic or My weights (Upgrade figure > General)."]
            or L["What one point of it is worth to you. 0 leaves it out. Default: 0. Needs Source set to Automatic or My weights (Upgrade figure > General)."],
        get = function() return WeightsPage.Get(build, one.key) end,
        set = function(n) WeightsPage.Set(build, one.key, math.floor(n * 100 + 0.5) / 100) end,     -- a step's own rounding is no weight
    }
end

local function importBox(ctx, into)
    local box, label = H.AceGUI:Create("EditBox"), L["Import a Pawn string"]
    box:SetLabel(label)
    box:SetFullWidth(true)
    box:SetDisabled(WeightsPage.Idle())
    box:SetCallback("OnEnterPressed", function(_, _, text)
        if type(H.RefuseInCombat) == "function" and H.RefuseInCombat("import", "upgrade") then return end
        if WeightsPage.Import(shown, text) then H.RefreshPanel(ctx, true) end
    end)
    H.AttachTooltip(box, label, L["Paste what Pawn's Export gives you and press Enter. It takes the place of every weight for the build shown. Needs Source set to Automatic or My weights (Upgrade figure > General)."])
    ctx.refreshers[#ctx.refreshers + 1] = function() box:SetDisabled(WeightsPage.Idle()) end
    into:AddChild(box)
end

function WeightsPage.Render(ctx)
    drawnOn = ctx
    shown = picker:Get(stored())
    local sections = WeightsPage.Sections(shown)
    local more = hint(shown, sections)
    H.TextRow(ctx, L["What one point of each stat is worth to you. An item is worth its stats times these, and the figure compares two items' worth."],
        { gapBelow = true })
    if more then H.TextRow(ctx, more, { gapBelow = true }) end
    Builds.Row(ctx, {
        picker = picker, stored = stored, shown = function() return shown end,
        press = function(build) askClear(build.name, build, Builds.Loses(stored(), build)) end,
        label = L["Weights for"],
        desc = L["Whose weights these are. Yours are chosen for you, and the figure uses them. Others wait until you play them."],
        button = L["Clear these weights\226\128\166"],
        buttonDesc = L["Set every weight of this build back to 0. Asks first."],
    })
    H.RenderGrid(ctx, { { wide = true, make = importBox } })
    for _, section in ipairs(sections) do
        H.Section(ctx, section.label)
        local items = {}
        for i, one in ipairs(section.keys) do items[i] = slider(shown, one) end
        H.RenderGrid(ctx, items)
    end
    local scroll = H.EnsureScroll(ctx)
    if scroll then scroll:DoLayout() end
end
