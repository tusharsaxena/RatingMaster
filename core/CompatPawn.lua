local _, NS = ...
-- core/CompatPawn.lua — Pawn, an optional addon, and what LibKa0s reads about your build for it (compat).
--
--   Compat.TalentTree()                  WoW Forever: the talent tree with the most of your points, by its
--                                        place; nil on a tie, with no points, and on Retail
--   Compat.PlayedRole()                  "TANK" | "HEALER" | "DAMAGER" | nil
--   Compat.PawnLoaded()                  whether Pawn is here at all
--   Compat.PawnReady()                   whether it has finished starting up
--   Compat.PawnScale(who, link)          the name of the scale your items are valued on, or nil when it has none for
--                                        you; who = { class, spec, tree, role }
--   Compat.PawnValue(link, scale)        the item's value WITH its enchant and gems, or nil
--   Compat.PawnWorth(stats, scale)       what some points are worth on a scale; stats = { [Pawn's own name] = n }
--   Compat.OnPawnWindowClosed(fn)        fn() each time Pawn's own window closes; whether it could be asked
--
-- Pawn is CC BY-NC-ND: its public functions are called and none of its code is copied. Every call is under
-- Compat.Try, so an error of Pawn's is never this addon's. Finding the scale is LibKa0s-Verdict-1.0's. The value is
-- read here, because the library's own read leaves the enchant and gems out (its PawnItemValue).
--
-- PawnGetItemData fills a hidden tooltip of Pawn's own the first time it meets an item, and every item
-- callback runs on that tooltip too. Whoever calls this from such a callback has to guard against meeting itself.

local Compat = NS.Compat

local function verdict() return LibStub and LibStub("LibKa0s-Verdict-1.0", true) or nil end

-- One of the library's client reads, or nil when the library or the read is missing.
local function read(name, ...)
    local lib = verdict()
    local fn = lib and lib.Reads and lib.Reads[name]
    if not fn then return nil end
    local ok, got = Compat.Try(name, fn, ...)
    if not ok or Compat.IsSecret(got) then return nil end
    return got
end

function Compat.TalentTree()
    local tree = read("PlayerTalentTree")
    return tree and tree.index or nil
end

function Compat.PlayedRole() return read("PlayerRole") end

function Compat.PawnLoaded() return type(Compat.Resolve("PawnGetItemData")) == "function" end

function Compat.PawnReady() return Compat.PawnLoaded() and read("PawnIsReady") == true end

function Compat.PawnValue(link, scale)
    local data = Compat.Read("table", 1, "PawnGetItemData", link)
    return data and Compat.Read("number", 1, "PawnGetSingleValueFromItem", data, scale) or nil
end

-- Without an item's level, Pawn adds nothing for sockets or reforging: there are none here.
function Compat.PawnWorth(stats, scale) return Compat.Read("number", 1, "PawnGetItemValue", stats, nil, nil, scale) end

-- With no tree or specialization to go by: the class's scale that values this item highest.
local function bestOfClass(classID, link)
    local best, top
    for _, scale in ipairs(read("PawnClassScales", classID) or {}) do
        local value = Compat.PawnValue(link, scale.name)
        if value and (not top or value > top) then best, top = scale.name, value end
    end
    return best
end

function Compat.PawnScale(who, link)
    local lib, client = verdict(), Compat.ClientKey()
    local list = lib and lib.ClassData and lib.ClassData.ForClient(client)
    local classID = list and list.CLASS_ID[who.class]
    if not classID then return nil end
    if who.spec or who.tree then
        return read("PawnVisibleScale", classID, who.spec, who.tree, who.role, client)
            or read("PawnScaleForSpec", classID, who.spec, who.tree, who.role, client)
    end
    return read("PawnCustomScale", classID) or bestOfClass(classID, link)
end

function Compat.OnPawnWindowClosed(fn)
    local window = Compat.Resolve("PawnUIFrame")
    if type(window) ~= "table" or type(window.HookScript) ~= "function" then return false end
    return (Compat.Try("PawnUIFrame.HookScript", window.HookScript, window, "OnHide", fn))
end
