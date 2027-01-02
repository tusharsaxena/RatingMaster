local _, NS = ...
-- modules/ItemTip.lua — the item tooltip hook: what goes on a tooltip, the text on the item's own lines
-- (modules/TipLines.lua) and the block under them (modules/TipBlock.lua), and when (spec §6).
--
-- THE HOOK. One item callback through LibKa0s-TooltipBlock-1.0, put on by the stand-up and taken off by the stand-down.
-- It writes to the game's own item tooltip and the one a chat link opens. A tooltip of another addon's is left alone,
-- and so is one the game forbids. The worn-item tooltips beside them get the text on their lines and no block.
--
-- NEVER ITSELF. Working out an upgrade figure can make Pawn fill a hidden tooltip of its own, and this callback runs for
-- that one too. The library's Guard refuses a call that comes while one is running.
--
-- NEVER TWICE. The tooltip is marked with the link the block was written for until it is cleared. The client clears a
-- bag item's tooltip and fills it again about five times a second, so a change of gear shows by itself. The item's own
-- lines need no mark: one that was written no longer reads as the game wrote it.
--
-- KEPT. An answer (modules/Answer.lua) stays the same table until something behind it changes, and what was drawn from
-- it stays with it. The settings are compared, not listened for. A repeat hover makes no garbage, but for
-- the question which copy it is when the item is one you wear.
--
-- STILL LOADING. An item the client is still fetching gets nothing. A bag item's comes with the next fill. For a tooltip
-- nobody fills again, it is asked for a few times more and added to the lines there. That runs AddLine and Show from
-- our own code, out of combat alone, and never fills the tooltip again.
--
-- THE KEY for full detail adds to the item's lines and to the block. A tooltip that fills itself again needs nothing. For any other the client is asked to, out of combat
-- (Compat.RefreshTooltip; docs/ARCHITECTURE.md, Taint Notes). That wipes what its owner wrote on it by hand, so
-- it is asked only when the tooltip has as many lines as the client's own fill left, and something on it changes with the key.

NS.ItemTip = {}
local ItemTip = NS.ItemTip
local Compat = NS.Compat

local TB = LibStub and LibStub("LibKa0s-TooltipBlock-1.0", true)
local block = NS.TipBlock.Block

local WAIT, TRIES = 0.3, 10                              -- seconds between two asks for an item still loading, and how many
local WARM_AFTER, WARM_AGAIN, WARM_TIMES = 3, 2, 3       -- seconds after a later start, between two tries, and how many

local weak = { __mode = "k" }
local views = setmetatable({}, weak)                     -- [answer] = { plain = { block, lines, keyed }, full = the same }; false for none
local waiting = setmetatable({}, weak)                   -- [tooltip] = { link, guid, tries, armed, loading }
local filled = setmetatable({}, weak)                    -- [tooltip] = its lines once the client had filled it
local answered = setmetatable({}, weak)                  -- [tooltip] = the link whose text changes with the key
local hooked, watched = false, false
local counters = { drawn = 0, written = 0 }

-- ── The settings, compared ────────────────────────────────────────────────────────────────────

local seen = { summary = {}, lines = {} }

local function groupMoved(profile, group)
    local before, changed = seen[group], false
    for key in pairs(NS.defaults.profile[group]) do
        local value = profile[group][key]
        if before[key] ~= value then before[key], changed = value, true end
    end
    return changed
end

-- Whether a setting the text is made from is another than last time. Compared by value, and the lists and the client's
-- quality colors, which the names of what you wear are written in, by identity. The stats' colors are tables in a table: the
-- stamp every write moves stands for them. EllesmereUI says nothing when its coloring is switched, so that is asked.
local function moved(profile)
    local quality, ours = Compat.QualityColors(), NS.StatColors.Ours()
    local changed = seen.lists ~= profile.stats.lists or seen.source ~= profile.upgrade.source or seen.quality ~= quality
        or seen.stamp ~= NS.Live.stamp or seen.ours ~= ours
    seen.lists, seen.source, seen.quality = profile.stats.lists, profile.upgrade.source, quality
    seen.stamp, seen.ours = NS.Live.stamp, ours
    local summary, lines = groupMoved(profile, "summary"), groupMoved(profile, "lines")
    return changed or summary or lines
end

local function drop() views = setmetatable({}, weak) end

-- ── What to draw ──────────────────────────────────────────────────────────────────────────────

local function detailed(cfg) return cfg.detail == "always" or Compat.ModifierDown(cfg.detail) end

-- Bright for a stat the item prints, or one that would come off for it, and dim for what only comes of other stats.
local function namer(answer, profile)
    if not (profile.colors.summary and answer.comparison) then return nil end
    local printed = NS.StatColors.Printed(answer.item, answer.comparison.columns)
    return function(key, words) return NS.StatColors.Paint(key, printed[key] == true, words) end
end

local function blockOf(answer, profile, detail)
    return NS.TipView.Build(answer, { name = namer(answer, profile), cfg = profile.summary, list = NS.StatLists.For(NS.Context.Get()), detail = detail,
        source = profile.upgrade.source, size = Compat.TooltipTextSize() }) or false
end

local function dim(key, words) return NS.StatColors.Paint(key, false, words) end

local function linesOf(answer, profile, detail)
    local ours, colors = NS.StatColors.Ours(), profile.colors
    if not (profile.lines.enabled or ours) then return false, false end
    local ctx, cfg = NS.Context.Get(), profile.summary
    local function own(text, line) return NS.StatColors.Line(text, line, ctx.primary, colors.amounts) end
    local texts, keyed = NS.TipLines.Build(answer, { list = NS.StatLists.For(ctx), ctx = ctx, detail = detail,
        decimals = cfg.decimals, estimates = cfg.estimates, silent = not profile.lines.enabled,
        own = ours and own or nil, name = colors.gives and dim or nil })
    return texts or false, keyed
end

--- What the tooltip gets for an answer: TipView.Build's and TipLines.Build's, each false for none. The preview
--- (modules/Preview.lua) asks here too, so that it cannot differ.
--- @return table|boolean block, table|boolean lines
function ItemTip.Build(answer, profile, detail) return blockOf(answer, profile, detail), (linesOf(answer, profile, detail)) end

-- ItemTip.Build's two, kept, and whether the key changes the lines.
local function viewsOf(answer, profile)
    if moved(profile) then drop() end
    local have = views[answer]
    if not have then
        have = {}
        views[answer] = have
    end
    local detail = detailed(profile.summary)
    local which = detail and "full" or "plain"
    local view = have[which]
    if not view then
        view = { block = blockOf(answer, profile, detail) }
        view.lines, view.keyed = linesOf(answer, profile, detail)
        have[which] = view
    end
    return view.block, view.lines, view.keyed
end

-- NS.Answer.For, timed while a capture runs.
local function ask(link, guid)
    local Perf = NS.Perf
    local t0 = Perf.on and debugprofilestop()
    local answer, why = NS.Answer.For(link, guid)
    if t0 then Perf.Note("itemAnswer", debugprofilestop() - t0, "itemTip") end
    return answer, why
end

-- ── An item still loading ─────────────────────────────────────────────────────────────────────

local retry

local function wait(tip, link, guid)
    local one = waiting[tip]
    if not one or one.link ~= link then
        one = { link = link, tries = 0, armed = one and one.armed }
        waiting[tip] = one
    end
    one.guid, one.loading = guid, true
    if one.armed then return end
    if one.tries >= TRIES then
        NS.Debug("Tip", "given up after %s tries: %s, or an item you wear, is still loading", TRIES, link)
        return
    end
    one.tries, one.armed = one.tries + 1, true
    NS.addon:ScheduleTimer(retry, WAIT, tip)
end

-- Waits for the item, or says that it can be read now, by the next fill or by our own asking. While the game hides a value
-- nobody can tell. What was loading may be an item you wear, which this one is compared with.
local function follow(tip, link, guid, why)
    if why == "pending" then return wait(tip, link, guid) end
    local one = waiting[tip]
    if why == "secret" or not one or not one.loading or one.link ~= link then return end
    one.loading = false
    NS.Debug("Tip", "no longer waited for: %s", link)
end

-- The tooltips the block goes on. A worn-item tooltip beside one of them gets the text on its lines alone.
local function covered(tip) return rawequal(tip, GameTooltip) or rawequal(tip, ItemRefTooltip) end

local function drawBlock(tip, link, view)
    if not view or not NS.TipBlock.Draw(tip, view) then return false end
    block:Mark(tip, link)
    counters.drawn = counters.drawn + 1
    NS.DebugLog.DebugForget("tip")
    return true
end

ItemTip.Covers = covered

-- ── The debug log ─────────────────────────────────────────────────────────────────────────────
-- A bag item's tooltip is filled about five times a second, so a line is written only when it says something else than the
-- last, and a block that was drawn makes the next one news again. The words are constants: nothing is built for a line
-- nobody reads.

local WHY = { pending = "it, or an item you wear, is still loading", secret = "the game hides a value it needs" }

local function noBlock(link, why) NS.DebugChanged("tip", "Tip", "no block for %s: %s", link, why) end

local function noAnswer(link, why) noBlock(link, WHY[why] or "it is not something you wear") end

-- Why an item that was read has no block.
local function blockless(answer, view, cfg)
    if view then return "the tooltip did not take it" end
    if not cfg.enabled then return "the block is switched off" end
    if not answer.comparison then return "your class can never use it" end
    if not NS.TipView.Wanted(answer, cfg) then return "you wear it, and the block is off for what you wear" end
    return "there is nothing to say about it"
end

--- Write what there is to say about `link` on `tip`. Answers whether anything was.
local function write(tip, link, guid)
    local main = covered(tip)
    local answer, why = ask(link, guid)
    if main then
        answered[tip] = nil
        follow(tip, link, guid, why)
    end
    if not answer then
        if main then noAnswer(link, why) end
        return false
    end
    local profile = NS.Live
    local view, lines, keyed = viewsOf(answer, profile)
    if main and (keyed or NS.TipView.Wanted(answer, profile.summary)) then answered[tip] = link end
    -- The item's lines before the block's, so that only what the game wrote is read.
    local wrote = lines and NS.TipLines.Write(tip, lines) or 0
    counters.written = counters.written + wrote
    if not main then return wrote > 0 end
    if drawBlock(tip, link, view) then return true end
    noBlock(link, blockless(answer, view, profile.summary))
    return wrote > 0
end

local function wanted(profile) return profile.summary.enabled or profile.lines.enabled or profile.colors.own end

-- Why nothing may go on this tooltip now; nil when it may.
local function barred(tip)
    if not NS.MayShow() then return "General visibility hides it now" end
    if not wanted(NS.Live) then return "the block, the text on the lines and the item's own colors are all switched off" end
    if not TB.Writable(tip) then return "the tooltip may not be written on" end
    return nil
end

retry = function(tip)
    local one = waiting[tip]
    if not one then return end
    one.armed = false
    if barred(tip) then return end
    if Compat.InCombatLockdown() then                                  -- and the tooltip itself is asked nothing then
        if one.loading then NS.DebugChanged("wait", "Tip", "%s was still loading, and is not asked for in combat", one.link) end
        return
    end
    if Compat.ShownLink(tip) ~= one.link or block:Marked(tip, one.link) then return end
    local untouched = filled[tip] ~= nil and filled[tip] == TB.NumLines(tip)
    if not block:Guard(write, tip, one.link, one.guid) then return end
    if untouched then filled[tip] = TB.NumLines(tip) end               -- the lines just added are ours
    tip:Show()
end

-- ── The hook ──────────────────────────────────────────────────────────────────────────────────

local function fill(tip, data)
    local link = Compat.TooltipLink(data)
    if not link then
        if covered(tip) then NS.DebugChanged("tip", "Tip", "no block: the tooltip does not say which item it shows") end
        return false
    end
    if block:Marked(tip, link) then return false end
    if waiting[tip] then waiting[tip].tries = 0 end                    -- a new fill is a new hover
    return write(tip, link, Compat.TooltipGuid(data))
end

local function onItem(tip, data)
    local main = covered(tip)
    if not main and not TB.IsComparison(tip) then return end
    local why = barred(tip)
    if why then
        if main then NS.DebugChanged("tip", "Tip", "no block: %s", why) end
        return
    end
    block:Guard(fill, tip, data)
end

-- ── The key ───────────────────────────────────────────────────────────────────────────────────

local function onFilled(tip, pieces)
    if hooked then filled[tip] = not pieces and TB.NumLines(tip) or nil end
end

local function fillAgain(tip)
    if tip == nil or not TB.Writable(tip) or Compat.RefillsItself(tip) then return end
    if not filled[tip] or filled[tip] ~= TB.NumLines(tip) then return end
    local link = Compat.ShownLink(tip)
    if link and answered[tip] == link then Compat.RefreshTooltip(tip) end
end

function NS.addon:OnDetailKey(_, pressed)
    if not hooked or not NS.MayShow() or Compat.InCombatLockdown() then return end
    local profile = NS.Live
    if not wanted(profile) or Compat.IsSecret(pressed) or type(pressed) ~= "string" then return end
    if pressed:sub(2):lower() ~= profile.summary.detail then return end          -- "LSHIFT", "RCTRL"
    fillAgain(GameTooltip)
    fillAgain(ItemRefTooltip)
end

-- ── Up and down ───────────────────────────────────────────────────────────────────────────────

-- The table of the client's strings costs a few milliseconds once, so it is made before the first hover needs it, a few
-- rows a frame and out of combat. Some of its words are fetched, and are asked for again a little later.
local function warm(times)
    if NS.LineText.Refresh() and times < WARM_TIMES then NS.addon:ScheduleTimer(warm, WARM_AGAIN, times + 1) end
end

local Stepper = LibStub and LibStub("LibKa0s-Stepper-1.0", true)
local learning = Stepper and Stepper:New({
    name = "client words", step = function() return NS.LineText.Step() end, lifecycle = NS.Lifecycle,
    onDone = function() NS.addon:ScheduleTimer(warm, WARM_AGAIN, 2) end,
    debug = function(tag, message) NS.Debug(tag, "%s", message) end,
})

local function learn()
    if NS.IsStoodDown() then return end
    if learning then learning:Start() else warm(1) end
end

-- In the idle moment after a session's login (performance-§13). A later stand-up finds the job queued or done, and waits
-- for a moment of its own.
local function learnLater()
    if Stepper and Stepper.WhenIdle("RatingMaster:words", learn) then return end
    NS.addon:ScheduleTimer(learn, WARM_AFTER)
end

local function hasRatingBuster() return Compat.Read("boolean", 1, "C_AddOns.IsAddOnLoaded", "RatingBuster") == true end

-- RatingBuster writes the same facts, so each stat reads twice. One line a session says why; nothing is turned off
-- (spec §8).
local told = false
local function tellOfRatingBuster()
    if told or not hasRatingBuster() then return end
    told = true
    NS.Print(NS.L["RatingBuster is on too, so item tooltips explain each stat twice. Turn one of the two addons off to see it once."])
end

--- For the diagnostics report and the suites.
function ItemTip.Counters() return hooked, counters.drawn, counters.written end

-- The two addons this one asks about: a state line, held until logging is turned on.
local function tellOfOthers()
    NS.DebugAtEnable("Init", "Pawn: %s, RatingBuster: %s", Compat.PawnLoaded() and "loaded" or "not there",
        hasRatingBuster() and "loaded" or "not there")
end

NS.STAND_UP[#NS.STAND_UP + 1] = function()
    tellOfOthers()
    if not block then return end
    hooked = TB.HookType("Item", onItem)
    if hooked then
        learnLater()
        tellOfRatingBuster()
    end
    if watched then return end                                         -- these hooks stay, and do nothing while it is down
    watched = true
    Compat.HookFilled(GameTooltip, onFilled)
    Compat.HookFilled(ItemRefTooltip, onFilled)
end

NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    drop()
    waiting, filled, answered = setmetatable({}, weak), setmetatable({}, weak), setmetatable({}, weak)
    if learning then learning:Cancel() end
    if not hooked then return end
    TB.UnhookType("Item", onItem)
    hooked = false
    block:ReleaseAll()
end

NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "MODIFIER_STATE_CHANGED", "OnDetailKey" }

-- Some words carry their color in them: Gain and lose, and the text on the item's lines.
if NS.Skin.OnLooksChanged then NS.Skin.OnLooksChanged(drop) end
