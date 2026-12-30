local _, NS = ...
-- modules/Answer.lua — everything the tooltip needs to know about a link, worked out once (spec §9).
--
--   Answer.For(link, guid) -> { item, result, comparison }, or nil and why
--     item         modules/Reader.lua's Item
--     result       what the item gives you, by catalog key: the better or first column's, so that a line's text and the
--                  block agree; on top of what you wear when there is no comparison
--     comparison   modules/Comparer.lua's, each column with its upgrade figure; nil when your class can never use it
--     why          "pending"   something has not loaded yet: ask again
--                  "secret"    something may not be read now: show nothing
--                  nil         not something you wear
--     guid         which of your items it is, where the tooltip says so. With it a second copy of what you wear is told
--                  from the one you wear and compared like any other item
--   Answer.Make(item, worn, ctx, score, spare) -> the same from Items already read, or nil and why; nothing is kept
--   Answer.Drop()  forget everything
--
-- An answer is kept until your gear, talents, specialization, role or level change (Context.Signature), your weights or the
-- figure's source change, or Pawn's window closes. A repeat hover is one table lookup, and for
-- an item you wear the question which copy it is. "pending" and
-- "secret" are never kept.
--
-- It hears no event and compares settings instead of listening for them. The weights are compared as a table, by
-- identity: every settings write stores a new one (settings/Schema.lua).

NS.Answer = {}
local Answer = NS.Answer
local Compat = NS.Compat

local MOST = 500                         -- items kept: an afternoon at the auction house must not grow for ever
local TRIES = 10                         -- how often an answer whose figure is pending is made again

local answers, spares, items, tries, held = {}, {}, {}, {}, 0      -- `spares` are the answers for a second copy
local signature, source, weights, useEffects
local listening = false
local AGAIN = 30                         -- seconds until an item whose effect had no words is read anew
local again                              -- when that is, while there is such an item

function Answer.Drop()
    answers, spares, items, tries, held = {}, {}, {}, {}, 0
    again = nil
end

-- Pawn tells nobody when a scale is edited, but its window has to close before you look at an item again. The hook cannot
-- be taken off, so it asks whether the addon is up.
local function listen()
    if not listening then listening = Compat.OnPawnWindowClosed(function() if not NS.IsStoodDown() then Answer.Drop() end end) end
end

local function refresh(now)
    if again and GetTime() >= again then Answer.Drop() end
    local cfg = NS.Live.upgrade
    if now == signature and cfg.source == source and cfg.weights == weights and cfg.useEffects == useEffects then return end
    signature, source, weights, useEffects = now, cfg.source, cfg.weights, cfg.useEffects
    Answer.Drop()
end

local function itemOf(link)
    local item, why = items[link], nil
    if not item then
        item, why = NS.Reader.Read(link)
        items[link] = item
        if item and item.wordless then again = again or GetTime() + AGAIN end
    end
    return item, why
end

-- What you wear in the slots the item can go in, or nil and "secret".
local function wornFor(item, ctx)
    local worn = {}
    for _, slot in ipairs(NS.Comparer.Slots(item, ctx) or {}) do
        local link = ctx.worn[slot]
        if link then
            local have, why = itemOf(link)
            if why == "secret" then return nil, why end
            worn[slot] = have                    -- left out while it loads: Compare then says "pending"
        end
    end
    return worn
end

--- Items in, an answer out: Comparer.Compare's arguments, `score` being its opts.score.
function Answer.Make(item, worn, ctx, score, spare)
    local comparison, why = NS.Comparer.Compare(item, worn, ctx, { score = score, spare = spare })
    if why then return nil, why end
    local result = comparison and comparison.columns[comparison.best or 1].result
        or NS.Converter.Convert(item.stats, ctx, { item = item })
    return { item = item, result = result, comparison = comparison }
end

-- The whole pipeline once. The last return is "pending" when only the figure is missing.
local function work(link, ctx, spare)
    local item, why = itemOf(link)
    if not item then return nil, why end
    local worn, whyWorn = wornFor(item, ctx)
    if not worn then return nil, whyWorn end
    local cfg, late = NS.Live.upgrade, nil
    local made, whyNot = Answer.Make(item, worn, ctx, function(one, off)
        local upgrade, wait = NS.Score.Upgrade(one, off, cfg, ctx)
        late = late or wait
        return upgrade
    end, spare)
    return made, whyNot, late
end

local function keep(link, answer, spare)
    if held >= MOST then Answer.Drop() end
    held = held + 1
    local kept = spare and spares or answers             -- after the drop, which makes both anew
    kept[link] = answer
end

-- The kept answer, or a new one that is kept. `spare` is for a second copy of what you wear.
local function answerFor(link, spare)
    local kept = (spare and spares or answers)[link]
    if kept ~= nil then return kept or nil end
    listen()
    local ctx = NS.Context.Get()
    refresh(NS.Context.Signature())              -- reading the character can fill a hole a fight left
    local answer, why, late = work(link, ctx, spare)
    if why then return nil, why end
    if late then
        tries[link] = (tries[link] or 0) + 1
        if tries[link] < TRIES then return answer end
    end
    keep(link, answer or false, spare)
    return answer
end

-- Whether this is another copy than the one you wear. Asked anew each time: putting the copy on changes no link.
local function isSpare(answer, guid)
    if not guid then return false end
    for _, slot in ipairs(NS.Comparer.Slots(answer.item, NS.Context.Get()) or {}) do
        if NS.Context.Get().worn[slot] == answer.item.link then
            local worn = Compat.WornGuid(slot)
            if worn == nil or worn == guid then return false end
        end
    end
    return true
end

--- @return table|nil answer, string|nil why
function Answer.For(link, guid)
    if Compat.IsSecret(link) then return nil, "secret" end
    if type(link) ~= "string" then return nil end
    refresh(NS.Context.Signature())
    local answer, why = answerFor(link)
    local comparison = answer and answer.comparison
    if comparison and comparison.mode == "worn" and isSpare(answer, guid) then return answerFor(link, true) end
    return answer, why
end

NS.STAND_DOWN[#NS.STAND_DOWN + 1] = Answer.Drop
