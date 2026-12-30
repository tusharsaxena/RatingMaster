local _, NS = ...
-- core/Compat.lua — the compat family's root (compat): every client read Rating Master makes goes
-- through NS.Compat, so feature modules never touch a varying or deprecated API directly.
--
-- THE CLIENT (clients-§3). The client questions (IsForever, IsRetail, ClientKey, ForClient) are
-- LibKa0s-Compat-1.0 members, routed here with a library-absent stub each. This is the ONE file in
-- the addon that reads a WOW_PROJECT_* constant; every other file asks NS.Compat. Feature presence on
-- a client is a declaration through ForClient (clients-§4), never feature detection.
--
-- LOAD-BEARING POSITION: straight after core/Namespace.lua and before every file that asks the client.

NS.Compat = NS.Compat or {}
local Compat = NS.Compat
local CompatLib = LibStub and LibStub("LibKa0s-Compat-1.0", true)

--- True when `v` is a 12.0 secret value: the library's guard, else the same one-rung body.
local isSecret = CompatLib and CompatLib.IsSecret or function(v)
  return issecretvalue ~= nil and issecretvalue(v) and true or false
end

--- The guard every read of a character, item or tooltip value goes through before the value is
--- compared, added, joined or indexed.
Compat.IsSecret = isSecret

-- ── The client: LibKa0s-Compat-1.0's, with the stub arm (clients-§3) ──────────────────────────
-- The nil guard keeps a client with neither constant from reading as Forever (nil == nil).

local function isForeverStub()
  return WOW_PROJECT_CAMELOT ~= nil and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT
end

local function isRetailStub()
  return WOW_PROJECT_MAINLINE ~= nil and WOW_PROJECT_ID == WOW_PROJECT_MAINLINE and not isForeverStub()
end

local function clientKeyStub()
  if isForeverStub() then return "forever" end
  if isRetailStub() then return "retail" end
  return nil
end

local CLIENT_TOKENS = { retail = true, forever = true, both = true }

local function forClientStub(clients)
  if clients == nil or clients == "both" then return true end
  if type(clients) ~= "table" then error('ForClient: unknown client "' .. tostring(clients) .. '"', 2) end
  local key, hit = clientKeyStub(), false
  for _, token in ipairs(clients) do
    if not CLIENT_TOKENS[token] then error('ForClient: unknown client "' .. tostring(token) .. '"', 2) end
    hit = hit or token == "both" or token == key
  end
  return hit
end

--- Whether this is a WoW Forever client. Exactly one boolean.
Compat.IsForever = CompatLib and CompatLib.IsForever or isForeverStub

--- Whether this is a Retail client (the mainline project id and NOT Forever). Exactly one boolean.
Compat.IsRetail = CompatLib and CompatLib.IsRetail or isRetailStub

--- The client's key: "retail", "forever", or nil when the project constants say neither. The key a
--- per-client table is seeded by, once (clients-§5).
Compat.ClientKey = CompatLib and CompatLib.ClientKey or clientKeyStub

--- Whether a `clients` declaration (nil, "both", or an array of "retail" / "forever" / "both")
--- includes this client; nil means both (clients-§4). An unknown token raises on any client.
Compat.ForClient = CompatLib and CompatLib.ForClient or forClientStub

-- ── Calls that may fail ──────────────────────────────────────────────────────────────────────

-- One line for each distinct error. An error's own words can hold a secret, and then they are not looked at.
local function caught(site, err)
  if isSecret(err) then
    err = "an error whose words are hidden"
  elseif type(err) ~= "string" then
    err = "an error that is a " .. type(err)
  end
  NS.DebugOnce(site .. "\n" .. err, "Compat", "%s raised: %s", site, err)
end

local function answered(site, ok, ...)
  if not ok and NS.State and NS.State.debug then caught(site, (...)) end
  return ok, ...
end

--- pcall, with a [Compat] line for the error while logging is on. Call-time only: core/State.lua and the log load later.
--- @param site string what is called, for the line; never something the client answered
function Compat.Try(site, fn, ...) return answered(site, pcall(fn, ...)) end

-- ── The world ────────────────────────────────────────────────────────────────────────────────

--- Whether the player's combat lockdown is on. False where the API is absent.
--- @return boolean
function Compat.InCombatLockdown()
  return InCombatLockdown ~= nil and InCombatLockdown() == true
end
