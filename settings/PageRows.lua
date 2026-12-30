local _, NS = ...
-- settings/PageRows.lua — the rows of Item lines, Summary, Stats, Comparison and Upgrade figure. settings/Pages.lua draws
-- the pages, settings/StatsPage.lua and settings/WeightsPage.lua what the two `map` rows hold.
--
-- No row has an `onChange`: the tooltip reads its settings at each hover. A row that would do nothing just now is
-- disabled and its tooltip names the row it needs. Two rows of the first design stand under Comparison, so that page
-- holds what is about comparing: Show on items you wear, and Hide the game's own comparison lines.
--
-- LOAD-BEARING: after settings/OptionsSetup.lua and before settings/Pages.lua, whose hooks go by the group names.

local L = NS.L
local P = NS.defaults.profile
local GENERAL, LOOK, SHOWS = L["General"], L["Look"], L["What it shows"]

NS.WEIGHTS_TAB = L["My weights"]

local function get(path) return NS.GetSetting(path) end
local function blockOff() return get("summary.enabled") == false end
local function linesOff() return get("lines.enabled") == false end
local function bothOff() return blockOff() and linesOff() end

local function choice(value, text) return { value = value, text = text } end

-- ── Item lines ────────────────────────────────────────────────────────────────────────────────

NS.RegisterSchemaRows({
    { path = "lines.enabled", page = "lines", group = GENERAL, type = "bool", default = P.lines.enabled,
      label = L["Show text on item lines"],
      desc = L["Say what a stat gives your character right after it, on the item's own line. The items you wear get it too, beside the tooltip. Default: on."] },
})

-- ── Summary ───────────────────────────────────────────────────────────────────────────────────

local function look(row)
    row.page, row.group, row.subgroup, row.type = "summary", GENERAL, LOOK, row.type or "string"
    row.widget, row.default = "Dropdown", P.summary[row.path:match("%.(.+)$")]
    return row
end

local function shows(name, label, desc, off)
    return { path = "summary." .. name, page = "summary", group = GENERAL, subgroup = SHOWS, type = "bool",
             default = P.summary[name], label = label, desc = desc, disabledIf = off or blockOff }
end

-- While no number can be an estimate the row would be a dead switch.
local estimates = shows("estimates", L["Mark estimates with ~"],
    L["Put a ~ before a number that comes from a published formula and not from the game. The text on item lines follows it too. Default: on. Needs Show the summary, or Show text on item lines (Item lines > General)."],
    bothOff)
estimates.offered = function() return NS.Converter.HasEstimates() end

NS.RegisterSchemaRows({
    { path = "summary.enabled", page = "summary", group = GENERAL, type = "bool", default = P.summary.enabled, solo = true,
      label = L["Show the summary"],
      desc = L["Add a block under the item's text with what the item gives you and what changes when you wear it. While it is off, the game's own comparison lines come back. Default: on."] },
    look({ path = "summary.layout", label = L["Layout"], disabledIf = blockOff,
           values = { choice("table", L["Table"]), choice("bars", L["Bars"]), choice("gain", L["Gain and lose"]) },
           desc = L["How the changes are drawn: in columns, with a bar for each change, or as two short lists. With two places to put the item it is always a table. Default: Table. Needs Show the summary."] }),
    look({ path = "summary.show", label = L["Show"],
           disabledIf = function() return blockOff() or get("summary.layout") ~= "table" end,
           values = { choice("both", L["Total and change"]), choice("change", L["Change only"]), choice("total", L["Total only"]) },
           desc = L["What the table says about each stat: what the item gives, how much that is more or less than now, or both. Default: Total and change. Needs Show the summary, and Layout set to Table."] }),
    look({ path = "summary.detail", label = L["Full detail"], disabledIf = bothOff,
           values = { choice("shift", L["While holding Shift"]), choice("ctrl", L["While holding Ctrl"]),
                      choice("alt", L["While holding Alt"]), choice("always", L["Always"]) },
           desc = L["When item lines and the summary add the stats set to With Shift, and the summary what is not counted. Default: While holding Shift. Needs Show the summary, or Show text on item lines (Item lines > General)."] }),
    look({ path = "summary.decimals", type = "number", label = L["Decimals"], disabledIf = bothOff,
           values = { choice(0, "0"), choice(1, "1"), choice(2, "2") },
           desc = L["How many decimals a percentage has, on item lines too. Default: 2. Needs Show the summary, or Show text on item lines (Item lines > General)."] }),
    shows("heading", L["Heading"], L["Put the addon's name over the block. Default: on. Needs Show the summary."]),
    shows("badge", L["Upgrade figure"],
        L["Say how much better or worse the item is, at the right of the heading. Default: on. Needs Show the summary, and Source not set to Off (Upgrade figure > General)."],
        function() return blockOff() or get("upgrade.source") == "off" end),
    shows("hideUnchanged", L["Hide stats that do not change"],
        L["Leave out a stat that stays as it is. Default: off. Needs Show the summary."]),
    estimates,
    shows("uncounted", L["Say what is not counted"],
        L["List what the item does that no number here includes, such as a use effect. In full detail only. Default: on. Needs Show the summary."]),
})

-- ── Stats ─────────────────────────────────────────────────────────────────────────────────────

local function isMap(value) return type(value) == "table" end

NS.RegisterSchemaRows({
    { path = "stats.lists", page = "stats", group = GENERAL, type = "map", skipRender = true, default = P.stats.lists,
      validate = isMap, label = L["Your lists of stats"],
      desc = L["Your own order of the stats and when each one shows, for each build you changed. Changed on the Stats page."] },
})

-- ── Comparison ────────────────────────────────────────────────────────────────────────────────

NS.RegisterSchemaRows({
    { path = "summary.worn", page = "comparison", group = GENERAL, type = "bool", default = P.summary.worn,
      label = L["Show on items you wear"], disabledIf = blockOff,
      desc = L["Show what an item you are wearing gives you. There is nothing to compare it with, so it has totals alone. Default: off. Needs Show the summary (Summary > General)."] },
    { path = "compare.hideGame", page = "comparison", group = GENERAL, type = "bool", default = P.compare.hideGame,
      label = L["Hide the game's own comparison lines"], disabledIf = blockOff,
      offered = function() return NS.TipCompare.Available() end,
      desc = L["Take the game's list of stat changes off the item you wear, shown beside the tooltip. The summary says the same. Default: on. Needs Show the summary (Summary > General)."] },
})

-- ── Upgrade figure ────────────────────────────────────────────────────────────────────────────

NS.RegisterSchemaRows({
    { path = "upgrade.source", page = "upgrade", group = GENERAL, type = "string", widget = "Dropdown", solo = true,
      default = P.upgrade.source, label = L["Source"],
      values = { choice("auto", L["Automatic"]), choice("pawn", L["Pawn"]), choice("weights", L["My weights"]),
                 choice("off", L["Off"]) },
      desc = L["Where the figure comes from. Automatic uses Pawn when it is on, and your own weights when it is not. Default: Automatic."] },
    { path = "upgrade.useEffects", page = "upgrade", group = GENERAL, type = "bool", default = P.upgrade.useEffects,
      label = L["Count use effects"], disabledIf = function() return get("upgrade.source") == "off" end,
      desc = L["Count a use effect that raises a stat for a while, spread over its cooldown: 30 Agility for 20 sec every 2 min is worth 5. Pawn leaves these out of its own numbers. Default: on. Needs Source not set to Off."] },
    { path = "upgrade.weights", page = "upgrade", group = NS.WEIGHTS_TAB, type = "map", skipRender = true,
      default = P.upgrade.weights, validate = isMap, label = L["My weights"],
      desc = L["What a point of each stat is worth to you, for each build. Changed on the My weights tab."] },
})
