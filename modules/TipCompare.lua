local _, NS = ...
-- modules/TipCompare.lua — takes the game's own changes off the worn items' tooltips (spec §6.6): "If you replace this
-- item, the following stat changes will occur:", the lines under it, and the hint about the key that goes with them.
--
--   TipCompare.Available()    whether this client writes them where they can be reached: no switch without it
--   TipCompare.Counters()     hooked, found, hidden: for the diagnostics report and the suites
--
-- HOW. A tooltip cannot give a line back, so a line's text is emptied, which leaves it no height. That is done after the
-- game wrote the lines and before it sizes the tooltip, so the tooltip shrinks by itself. Nothing of the game's is
-- replaced or called, and no size is read (docs/ARCHITECTURE.md, Taint Notes).
--
-- ONLY WHAT IS KNOWN. The client is asked for the same changes, and every line has to read as it answered. If one does
-- not, or is hidden, none is touched. What the game assumes is in core/CompatCompare.lua, all of it.
--
-- WHEN. The block stands in for these lines, so they stay wherever it does not go: with the block switched off, and
-- beside another addon's tooltip.

NS.TipCompare = {}
local TipCompare = NS.TipCompare
local Compat = NS.Compat

local TB = LibStub and LibStub("LibKa0s-TooltipBlock-1.0", true)

local BLANK = " "
local hooked = false
local found, hidden = 0, 0

local function textOf(tip, n)
    local fs = TB.LeftLine(tip, n)
    return fs and Compat.LineOf(fs)
end

-- The header's line. From the bottom, since the item's own lines are above it.
local function headerOf(tip, count)
    for n = count, 2, -1 do
        local text = textOf(tip, n)
        if text and Compat.IsComparisonHeader(text) then return n end
    end
    return nil
end

-- Whether a line reads as the client answered, whatever colors another addon gave it since.
local function same(text, line)
    if text == line then return true end
    return text ~= nil and NS.LineText.Plain(text) == NS.LineText.Plain(line)
end

local function sameFrom(tip, first, lines)
    for i = 1, #lines do
        if not same(textOf(tip, first + i - 1), lines[i]) then return false end
    end
    return true
end

-- The last line of the changes, or nil when they are not what the client answers.
local function lastOf(tip, header, lines)
    if not lines then return nil end
    if sameFrom(tip, header + 1, lines) then return header + #lines end
    -- "(With ... equipped in your off-hand)" between two blank lines' room: a blank, the name, then the changes.
    if textOf(tip, header + 1) == BLANK and textOf(tip, header + 2) and sameFrom(tip, header + 3, lines) then
        return header + 2 + #lines
    end
    return nil
end

local function withHint(tip, last)
    local hint = textOf(tip, last + 1) == BLANK and textOf(tip, last + 2)
    return hint and Compat.IsSwapHint(hint) and last + 2 or last
end

-- For the debug log: why lines that were found stay. Written only when it changes, for each of the two worn items alone,
-- and never with a line's text, which may be hidden.
local function leave(primary, why)
    NS.DebugChanged(primary and "compareFirst" or "compareSecond", "Compare",
        "the game's changes under the %s worn item were found and left: %s", primary and "first" or "second", why)
end

local function hide(manager, primary, tip)
    local header = headerOf(tip, TB.NumLines(tip) or 0)
    if not header then return end
    found = found + 1
    if textOf(tip, header - 1) ~= BLANK then return leave(primary, "the line above them is not the blank one expected") end
    -- What was asked before may be out of date, so it is asked again before giving up.
    local lines
    local last = lastOf(tip, header, Compat.ComparisonLines(manager, primary, false))
    if not last then
        lines = Compat.ComparisonLines(manager, primary, true)
        last = lastOf(tip, header, lines)
    end
    if not last then
        return leave(primary, lines and "they do not read as the client answered" or "the client did not say what they are")
    end
    for n = header - 1, withHint(tip, last) do TB.LeftLine(tip, n):SetText("") end
    hidden = hidden + 1
    NS.DebugLog.DebugForget(primary and "compareFirst" or "compareSecond")
end

local function mayHide()
    if not NS.MayShow() then return false end
    local profile = NS.Live
    return profile.compare.hideGame and profile.summary.enabled
end

local function onCompared(manager, primary)
    if not mayHide() then return end
    local Perf = NS.Perf
    local t0 = Perf.on and debugprofilestop()
    local main, tip = Compat.ComparedOn(manager, primary)
    if main and NS.ItemTip.Covers(main) and TB.Writable(tip) then hide(manager, primary, tip) end
    if t0 then Perf.Note("gameLines", debugprofilestop() - t0) end
end

function TipCompare.Available() return hooked end

function TipCompare.Counters() return hooked, found, hidden end

-- The hook cannot be taken off, so it is put on once, and asks each time whether the addon is up.
NS.STAND_UP[#NS.STAND_UP + 1] = function()
    if TB and not hooked then hooked = Compat.HookComparison(onCompared) end
end
