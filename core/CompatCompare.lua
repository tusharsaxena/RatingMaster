local _, NS = ...
-- core/CompatCompare.lua — the game's own item comparison (compat): the lines it writes under a worn item, and everything
-- this addon assumes about how it writes them. Read in Blizzard's interface source on 2026-12-30, where the file is the
-- same on both clients: Blizzard_SharedXMLGame/Tooltip/TooltipComparisonManager.lua.
--
--   Compat.HookComparison(fn)                   fn(manager, primary) after the game wrote one worn item's tooltip; whether
--                                               it could be asked for. A post-hook, which can never be taken off again
--   Compat.ComparedOn(manager, primary)         the tooltip of the item compared, and the worn item's beside it; or nil
--   Compat.ComparisonLines(manager, primary, afresh)
--                                               the changes the game wrote there, line by line; or nil. What was asked
--                                               last is kept for the same comparison, unless `afresh`
--   Compat.IsComparisonHeader(text)             "If you replace this item, ..."
--   Compat.IsSwapHint(text)                     "Press a key to cycle through ..."
--
-- WHAT IS ASSUMED. SetItemTooltip clears the worn item's tooltip, writes the item, and then: a blank line, the header,
-- perhaps a blank line and the name of a second item, GetItemComparisonDelta's lines as they are, and perhaps a blank line
-- and the hint. The tooltip is sized after that (AnchorShoppingTooltips). If the game does it any other way, the lines
-- asked for here are not the ones on the tooltip, and modules/TipCompare.lua then touches nothing.
--
-- The manager and its tables are the game's: they are read and never written, and its functions are never called.
-- A read of something hidden answers nil.

local Compat = NS.Compat

local METHODS = { [0] = "single", [1] = "bothHands", [2] = "bagMainHand", [3] = "bagOffHand" }  -- Enum.TooltipComparisonMethod

local function plainTable(v)
    if Compat.IsSecret(v) or type(v) ~= "table" then return nil end
    return v
end

local function plainNumber(v)
    if Compat.IsSecret(v) or type(v) ~= "number" then return nil end
    return v
end

-- ── The hook ──────────────────────────────────────────────────────────────────────────────────

function Compat.HookComparison(fn)
    local manager = TooltipComparisonManager
    if type(manager) ~= "table" or type(manager.SetItemTooltip) ~= "function" or not hooksecurefunc then return false end
    if not (C_TooltipComparison and C_TooltipComparison.GetItemComparisonDelta) then return false end
    hooksecurefunc(manager, "SetItemTooltip", fn)
    return true
end

local function comparedOn(manager, primary)
    local main = plainTable(manager.tooltip)
    local beside = main and plainTable(main.shoppingTooltips)
    return main, beside and plainTable(beside[primary and 1 or 2])
end

function Compat.ComparedOn(manager, primary)
    if Compat.IsSecret(primary) then return nil end
    local ok, main, tip = Compat.Try("the tooltips compared", comparedOn, manager, primary)
    if not ok or not tip then return nil end
    return main, tip
end

-- ── The changes ───────────────────────────────────────────────────────────────────────────────

-- [primary] = { info, index, lines }: what was asked last, for the comparison `info` stands for.
local kept = { [true] = {}, [false] = {} }

-- GetItemComparisonDelta as the manager asks it. Only a comparison one to one says anything under a second item.
local function ask(manager, primary, info, index, more)
    local method = METHODS[plainNumber(info.method)]
    if not method or (not primary and method ~= "single") then return nil end
    local new, worn = plainTable(manager.comparisonItem), plainTable(info.item)
    if not primary then worn = plainTable(more[index]) end
    if not new or not worn then return nil end
    local second
    if method ~= "single" then
        if Compat.IsSecret(more[index]) then return nil end
        second = more[index]
    end
    return plainTable(C_TooltipComparison.GetItemComparisonDelta(new, worn, second,
        method == "bagMainHand" or method == "bagOffHand"))
end

local function allPlain(lines)
    for i = 1, #lines do
        if Compat.IsSecret(lines[i]) or type(lines[i]) ~= "string" then return false end
    end
    return #lines > 0
end

local function comparisonLines(manager, primary, afresh)
    local info, index = plainTable(manager.compareInfo), plainNumber(manager.comparisonIndex)
    local more = info and plainTable(info.additionalItems)
    if not more or not index then return nil end
    local have = kept[primary]
    if not afresh and rawequal(have.info, info) and have.index == index then return have.lines end
    local lines = ask(manager, primary, info, index, more)
    if not lines or not allPlain(lines) then return nil end
    have.info, have.index, have.lines = info, index, lines
    return lines
end

function Compat.ComparisonLines(manager, primary, afresh)
    if Compat.IsSecret(primary) then return nil end
    local ok, lines = Compat.Try("the comparison's lines", comparisonLines, manager, primary and true or false, afresh)
    return ok and lines or nil
end

-- ── The game's words ──────────────────────────────────────────────────────────────────────────

local HINTS = { "ITEM_COMPARISON_SWAP_ITEM_MAINHAND_DESCRIPTION", "ITEM_COMPARISON_SWAP_ITEM_OFFHAND_DESCRIPTION",
                "ITEM_COMPARISON_CYCLING_DISABLED_MSG_MAINHAND", "ITEM_COMPARISON_CYCLING_DISABLED_MSG_OFFHAND" }
local hints                                              -- { { before, after } }: what stands around the key, or the whole

local function readHints()
    hints = {}
    for _, name in ipairs(HINTS) do
        local words = _G[name]
        if type(words) == "string" and words ~= "" then
            local from, to = words:find("%%%d*%$?s")
            local one = from and { words:sub(1, from - 1), words:sub(to + 1) } or { words }
            if #one[1] + #(one[2] or "") > 0 then hints[#hints + 1] = one end
        end
    end
end

function Compat.IsComparisonHeader(text)
    return text == ITEM_DELTA_DESCRIPTION or text == ITEM_DELTA_MULTIPLE_COMPARISON_DESCRIPTION
end

local function around(text, before, after)
    if #text < #before + #after or text:sub(1, #before) ~= before then return false end
    return after == "" or text:sub(-#after) == after
end

function Compat.IsSwapHint(text)
    if not hints then readHints() end
    for _, one in ipairs(hints) do
        if not one[2] and text == one[1] or (one[2] and around(text, one[1], one[2])) then return true end
    end
    return false
end
