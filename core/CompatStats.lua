local _, NS = ...
-- core/CompatStats.lua — the client's stat, item and tooltip reads (compat), each safe to call on a
-- client that lacks it.
--
--   Compat.Resolve(name)            a global by dotted name ("C_Item.GetItemStats"), or nil
--   Compat.Call(name, ...)          "ok" and the packed returns { n = count, ... }; "absent" when this
--                                   client has no such function; "error" and { n = 1, message }
--   Compat.GlobalNames(prefixes)    every global name that starts with one of the prefixes, sorted
--   Compat.OnTooltipItem(fn)        fn(tooltip, data) after any tooltip is filled with an item; whether
--                                   this client took it. There is no way to take it back
--
-- A return may be a 12.0 secret. Nothing here looks at one: the caller asks Compat.IsSecret first.

local Compat = NS.Compat

--- @param name string a global name, or one namespace member ("C_Item.GetItemStats")
--- @return any the global, or nil where the client has none
function Compat.Resolve(name)
    local space, member = name:match("^([^.]+)%.(.+)$")
    if not space then return _G[name] end
    local holder = _G[space]
    if type(holder) ~= "table" then return nil end
    return holder[member]
end

local function pack(...) return { n = select("#", ...), ... } end

-- pcall's answer as Call gives it. The status is taken as an argument, never with table.remove: a list
-- with nils in it has no length to trust, and the values after one would land in the wrong place.
local function answered(ok, ...) return ok and "ok" or "error", pack(...) end

--- @return string status "ok" | "absent" | "error", table|nil returns
function Compat.Call(name, ...)
    local fn = Compat.Resolve(name)
    if type(fn) ~= "function" then return "absent" end
    return answered(pcall(fn, ...))
end

local function startsWithAny(name, prefixes)
    for _, prefix in ipairs(prefixes) do
        if name:sub(1, #prefix) == prefix then return true end
    end
    return false
end

--- Reads the whole global table once, so it is for a command the player types and never for a hover.
--- @return table names
function Compat.GlobalNames(prefixes)
    local out = {}
    for name in pairs(_G) do
        if type(name) == "string" and startsWithAny(name, prefixes) then out[#out + 1] = name end
    end
    table.sort(out)
    return out
end

--- @return boolean taken
function Compat.OnTooltipItem(fn)
    local add = Compat.Resolve("TooltipDataProcessor.AddTooltipPostCall")
    local kinds = Compat.Resolve("Enum.TooltipDataType")
    if type(add) ~= "function" or type(kinds) ~= "table" or kinds.Item == nil then return false end
    return (pcall(add, kinds.Item, fn))
end
