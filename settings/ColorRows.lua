local _, NS = ...
-- settings/ColorRows.lua — the rows of the Stat colors page: three switches, who colors the item's own stats, the amounts, and a
-- bright and a dim color for every stat this client has, by family (defaults/StatPalette.lua). settings/Pages.lua draws it.
--
-- No row has an `onChange`: every write moves NS.Live.stamp, which is how the kept text of a tooltip knows.
--
-- LOAD-BEARING: after settings/OptionsSetup.lua and before settings/Pages.lua, whose hooks go by the group name.

local L = NS.L
local P = NS.defaults.profile.colors
local GENERAL = L["General"]

local function off(path) return NS.GetSetting(path) == false end

local function row(name, more)
    more.path, more.page, more.group = "colors." .. name, "colors", GENERAL
    more.type, more.default = more.type or "bool", P[name]
    return more
end

local function choice(value, text) return { value = value, text = text } end

NS.RegisterSchemaRows({
    row("own", { label = L["Color the item's own stats"],
        desc = L["Give the name of each stat on an item's own lines its bright color, also where nothing is added after it. Default: on."] }),
    row("gives", { label = L["Color what each stat gives you"],
        disabledIf = function() return off("lines.enabled") and off("summary.enabled") end,
        desc = L["Give each name in the text added after a stat its softer color. The summary's softer names follow it too. Default: on. Needs Show text on item lines (Item lines > General), or Show the summary (Summary > General)."] }),
    row("summary", { label = L["Color the summary"], disabledIf = function() return off("summary.enabled") end,
        desc = L["Give the names in the summary their colors: bright for a stat printed on the item or on what would come off, softer for what only comes from other stats. Default: on. Needs Show the summary (Summary > General)."] }),
    row("amounts", { type = "string", widget = "Dropdown", label = L["Amounts on item lines"],
        disabledIf = function() return not NS.StatColors.Ours() end,
        values = { choice("signed", L["Green and red"]), choice("game", L["As the game writes them"]) },
        desc = L["The amount before a stat's name on a short line: green for more, red for less and white without a sign, or left alone. Default: Green and red. Needs Color the item's own stats, colored by Rating Master."] }),
    row("source", { type = "string", widget = "Dropdown", label = L["Stats on item lines colored by"], solo = true,
        disabledIf = function() return off("colors.own") end,
        offered = function() return NS.Compat.EllesmereColors() end,
        values = { choice("ratingmaster", L["Rating Master"]), choice("ellesmere", L["EllesmereUI"]) },
        desc = L["EllesmereUI colors the stats on item lines too. Choose whose colors they have. What Rating Master adds, and the summary, keep its own colors either way. Default: Rating Master. Needs Color the item's own stats."] }),
    row("asked", { skipRender = true, label = L["Asked who colors the stats"],
        desc = L["Whether this profile was asked who colors the stats, Rating Master or EllesmereUI."] }),
})

-- ── Every color ───────────────────────────────────────────────────────────────────────────────

local function color(family, key, which, label, desc)
    return { path = ("colors.%s.%s"):format(which, key), page = "colors", group = GENERAL, subgroup = family.label,
             type = "color", hasAlpha = false, default = P[which][key], label = label, desc = desc,
             offered = function() return NS.Catalog.Has(key) end }
end

local rows = {}
for _, family in ipairs(NS.StatPalette.FAMILIES) do
    for _, stat in ipairs(family) do
        local label = NS.Catalog.Get(stat[1]).label
        rows[#rows + 1] = color(family, stat[1], "bright", label,
            L["The color of this stat's name where an item prints it."])
        rows[#rows + 1] = color(family, stat[1], "dim", L["%s, softer"]:format(label),
            L["The color of this stat's name where it comes from another stat."])
    end
end
NS.RegisterSchemaRows(rows)
