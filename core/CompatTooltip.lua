local _, NS = ...
-- core/CompatTooltip.lua — what the block needs from the game's tooltips (compat): the item a tooltip shows, whether
-- it fills itself again, the modifier keys, and how the client writes a large number.
--
--   Compat.TooltipLink(data)        the full link of the item a tooltip was filled with, or nil when it may not be read
--   Compat.TooltipGuid(data)        which one of your items a tooltip was filled with, or nil when it is none or is hidden
--   Compat.WornGuid(slot)           the same of the item you wear there
--   Compat.ShownLink(tip)           the same, asked of the tooltip itself: nil while it is hidden
--   Compat.LineOf(fontString)       the text of one line, or nil when it is hidden or there is none
--   Compat.RefillsItself(tip)       whether the client fills this tooltip again by itself, about five times a second
--   Compat.HookFilled(tip, fn)      fn(tip, pieces) after every fill of the client's, all callbacks done; `pieces` when
--                                   its owner builds the tooltip bit by bit. A post-hook, never taken off again
--   Compat.RefreshTooltip(tip)      has the client fill it again; whether it could be asked
--   Compat.ModifierDown(key)        "shift" | "ctrl" | "alt"
--   Compat.GroupDigits(n)           a whole number in the client's own grouping ("12,345")
--   Compat.TooltipTextSize()        the size of the client's tooltip text; 12 when it cannot be told
--   Compat.EllesmereColors()        whether EllesmereUI colors the stats on item lines now (WoW Forever: Color Stats)
--   Compat.FrameSize(region)        width and height of a frame or text of our own, each nil when it cannot be told
--   Compat.RoomBeside(window)       the room at the left and at the right of a window, in its own units, or nil
--
-- Nothing here reads the size of a tooltip of the game's, which can be secret. A line's text can be too: LineOf is the one
-- read of it. These run on every hover, so none goes through Compat.Read, whose packed answer is garbage.

local Compat = NS.Compat

local function plainString(v)
    if Compat.IsSecret(v) or type(v) ~= "string" then return nil end
    return v
end

-- The way the tooltip itself finds its link (TooltipUtil.GetDisplayedItem): an item you hold by its guid, which gives
-- its suffix and enchant, any other by the link it was opened with.
function Compat.TooltipLink(data)
    if Compat.IsSecret(data) or type(data) ~= "table" then return nil end
    if Compat.IsSecret(data.guid) then return nil end
    local guid, ask = plainString(data.guid), C_Item and C_Item.GetItemLinkByGUID
    if guid and ask then
        local ok, link = Compat.Try("C_Item.GetItemLinkByGUID", ask, guid)
        link = ok and plainString(link)
        if link then return link end
    end
    return plainString(data.hyperlink)
end

function Compat.TooltipGuid(data)
    if Compat.IsSecret(data) or type(data) ~= "table" then return nil end
    return plainString(data.guid)
end

local places = {}                          -- [slot] = the client's own name for the place, made once

function Compat.WornGuid(slot)
    if places[slot] == nil then
        local make = Compat.Resolve("ItemLocation.CreateFromEquipmentSlot")
        places[slot] = make and make(Compat.Resolve("ItemLocation"), slot) or false
    end
    local guid = places[slot] and Compat.Read("string", 1, "C_Item.GetItemGUID", places[slot])
    if guid then return guid end
    return Compat.TooltipGuid(Compat.Read("table", 1, "C_TooltipInfo.GetInventoryItem", "player", slot))
end

function Compat.ShownLink(tip)
    if tip:IsShown() ~= true or type(tip.GetItem) ~= "function" then return nil end
    local ok, _, link = Compat.Try("GetItem", tip.GetItem, tip)
    return ok and plainString(link) or nil
end

function Compat.LineOf(fontString)
    local ok, text = Compat.Try("GetText", fontString.GetText, fontString)
    return ok and plainString(text) or nil
end

local function ownerRefills(tip)
    local owner = tip:GetOwner()
    return type(owner) == "table" and type(owner.UpdateTooltip) == "function"
end

-- GameTooltip_OnUpdate asks the owner's UpdateTooltip, and a bag's or the character sheet's button has one.
function Compat.RefillsItself(tip)
    local ok, refills = Compat.Try("the tooltip's owner", ownerRefills, tip)
    return not ok or refills
end

-- Every SetHyperlink, SetBagItem and the like ends in ProcessInfo (TooltipDataHandler.lua, the same on both clients).
function Compat.HookFilled(tip, fn)
    if type(tip) ~= "table" or type(tip.ProcessInfo) ~= "function" or not hooksecurefunc then return false end
    hooksecurefunc(tip, "ProcessInfo", function(_, info)
        fn(tip, not Compat.IsSecret(info) and type(info) == "table" and info.append == true)
    end)
    return true
end

-- Blizzard's code run from ours, so it is asked for out of combat alone (docs/ARCHITECTURE.md, Taint Notes).
function Compat.RefreshTooltip(tip)
    if type(tip.RefreshData) ~= "function" then return false end
    return (Compat.Try("RefreshData", tip.RefreshData, tip))
end

function Compat.ModifierDown(key)
    local down
    if key == "shift" then down = IsShiftKeyDown and IsShiftKeyDown()
    elseif key == "ctrl" then down = IsControlKeyDown and IsControlKeyDown()
    elseif key == "alt" then down = IsAltKeyDown and IsAltKeyDown() end
    return not Compat.IsSecret(down) and down == true
end

function Compat.GroupDigits(n)
    local text = ("%d"):format(n)
    if n < 1000 or not BreakUpLargeNumbers then return text end
    local ok, grouped = Compat.Try("BreakUpLargeNumbers", BreakUpLargeNumbers, n)
    return ok and plainString(grouped) or text
end

local function measured(region, method)
    local fn = type(region) == "table" and region[method]
    if type(fn) ~= "function" then return nil end
    local ok, v = Compat.Try(method, fn, region)
    if not ok or Compat.IsSecret(v) or type(v) ~= "number" then return nil end
    return v
end

-- A private entry of that addon, so anything but a plain `true` is "no".
function Compat.EllesmereColors()
    local addon = EllesmereUI
    local stats = type(addon) == "table" and addon._SimplifiedStats
    local get = type(stats) == "table" and stats.Get
    if type(get) ~= "function" then return false end
    local ok, on = Compat.Try("EllesmereUI._SimplifiedStats.Get", get, "colors")
    return ok and not Compat.IsSecret(on) and on == true
end

function Compat.FrameSize(region) return measured(region, "GetWidth"), measured(region, "GetHeight") end

function Compat.RoomBeside(window)
    local left, right, screen = measured(window, "GetLeft"), measured(window, "GetRight"), measured(UIParent, "GetRight")
    local mine, whole = measured(window, "GetEffectiveScale"), measured(UIParent, "GetEffectiveScale")
    if not (left and right and screen and mine and whole) or mine <= 0 then return nil end
    return left, screen * whole / mine - right
end

function Compat.TooltipTextSize()
    local font = GameTooltipText
    if type(font) ~= "table" or type(font.GetFont) ~= "function" then return 12 end
    local _, size = font:GetFont()
    if Compat.IsSecret(size) or type(size) ~= "number" or size <= 0 then return 12 end
    return size
end
