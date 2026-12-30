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

-- Compat.Try's answer as Call gives it. The status is taken as an argument, never with table.remove: a list
-- with nils in it has no length to trust, and the values after one would land in the wrong place.
local function answered(ok, ...) return ok and "ok" or "error", pack(...) end

--- @return string status "ok" | "absent" | "error", table|nil returns
function Compat.Call(name, ...)
    local fn = Compat.Resolve(name)
    if type(fn) ~= "function" then return "absent" end
    return answered(Compat.Try(name, fn, ...))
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
    return (Compat.Try("TooltipDataProcessor.AddTooltipPostCall", add, kinds.Item, fn))
end

-- ── What an item gives (modules/Reader.lua) ───────────────────────────────────────────────────
--
--   Compat.ItemFacts(link)          { name, quality, equipLoc, classID, subClassID, setID }, or nil and why:
--                                   "pending" while the client is still fetching the item, "secret"
--   Compat.ItemStats(link)          C_Item.GetItemStats as { [KEY] = number }, or nil without an answer
--   Compat.ItemLines(link)          the item's tooltip as { { text, right, kind, gray, barred }, ... }, or nil and why
--   Compat.QualityColors()          the client's table of them. It makes a new one when the player changes a color
--   Compat.QualityColor(quality)    the client's color of an item's quality: r, g, b, or nil
--   Compat.SettleStat(...)          GetItemStats' number and the printed one, made into one
--   Compat.StatsMayHoldEnchants()   whether GetItemStats' numbers could have an enchant's in them
--   Compat.UseSpell(link)           the spell an item casts when you use it, or nil
--   Compat.SpellText(spell)         a spell's description in the client's language, or nil and "pending"
--
-- Everything the addon ASSUMES about GetItemStats is in ItemStats and SettleStat, so an answer from the
-- probe (P-ITEM1, P-ITEM2) changes one of these two and nothing else.

-- The packed returns of a call that worked, or nil.
local function answer(name, ...)
    local status, out = Compat.Call(name, ...)
    return status == "ok" and out or nil
end

local function plain(v, kind)
    if Compat.IsSecret(v) or type(v) ~= kind then return nil end
    return v
end

function Compat.ItemFacts(link)
    if Compat.IsSecret(link) then return nil, "secret" end
    local info = answer("C_Item.GetItemInfo", link)
    if not info then return nil end
    if Compat.IsSecret(info[1]) then return nil, "secret" end
    if info[1] == nil then return nil, "pending" end        -- the call also asks the client to fetch it
    local name = plain(info[1], "string")
    return { name = name ~= "" and name or nil, quality = plain(info[3], "number"), equipLoc = plain(info[9], "string"), classID = plain(info[12], "number"),
             subClassID = plain(info[13], "number"), setID = plain(info[16], "number") }
end

function Compat.UseSpell(link)
    return type(link) == "string" and Compat.Read("number", 2, "C_Item.GetItemSpell", link) or nil
end

function Compat.QualityColors() return plain(ITEM_QUALITY_COLORS, "table") end

function Compat.QualityColor(quality)
    if type(quality) ~= "number" then return nil end
    local colors = Compat.QualityColors()
    local color = colors and plain(colors[quality], "table")
    local r, g, b = color and plain(color.r, "number"), color and plain(color.g, "number"), color and plain(color.b, "number")
    if r and g and b then return r, g, b end
    return nil
end

-- Assumed: an ITEM_MOD_* or RESISTANCE*_NAME key to the amount the item prints. The full link is passed, so
-- a random suffix, a scaled level, an enchant and gems are the client's to read.
function Compat.ItemStats(link)
    local got = answer("C_Item.GetItemStats", link)
    local stats = got and plain(got[1], "table")
    if not stats then return nil end
    local out = {}
    for key, value in pairs(stats) do
        if plain(key, "string") and plain(value, "number") and value ~= 0 then out[key] = value end
    end
    return out
end

local function same(a, b) return math.abs(a - b) < 0.001 end

local LEAVES_OUT = { "forever", "retail" } -- where GetItemStats was seen to leave enchants and gems out
local RETAIL = { "retail" }

function Compat.StatsMayHoldEnchants() return not Compat.ForClient(LEAVES_OUT) end

--- One stat's amount, counted once. GetItemStats comes first; the printed lines settle what it leaves open.
--- @param sum number|nil what GetItemStats' keys for this stat add up to; nil when it has none
--- @param most number|nil the largest of those keys
--- @param own number what the item's own lines print
--- @param added number what its enchant and gem lines print
--- @return number
function Compat.SettleStat(sum, most, own, added)
    if not sum then return own + added end
    -- Two keys can be two names for one amount (spell power and spell damage): the lines say which.
    if not same(sum, most) and (same(most, own) or same(most, own + added)) then sum = most end
    -- GetItemStats leaves the enchant out (seen on both clients), so it is added unless the
    -- printed lines show it is in already. When the item prints nothing under this stat, its amount can equal the
    -- enchant's by chance ("chance to hit by 1.0%" and "+10 Hit"), which only an unknown client gets the doubt on.
    if same(sum, own + added) and (own ~= 0 or Compat.StatsMayHoldEnchants()) then return sum end
    -- Retail's function can be a point off what the item prints (4 beside "+5 Intellect", 12.1.7). The line is what you read.
    if own ~= 0 and Compat.ForClient(RETAIL) and math.abs(sum - own) <= 1 then return own + added end
    return sum + added
end

-- The client answers "" until it has fetched the words, which asking for the spell's data makes it do. A spell it
-- does not know answers nothing.
function Compat.SpellText(spell)
    local text, why = Compat.Read("string", 1, "C_Spell.GetSpellDescription", spell)
    if text == "" then Compat.Call("C_Spell.RequestLoadSpellData", spell) end
    if text == "" or why == "secret" then return nil, "pending" end
    return text
end

local LINE_KINDS = { ItemSpellTriggerOnUse = "use", ItemSpellTriggerOnEquip = "equip", ItemSpellTriggerOnProc = "proc",
                     ItemEnchantmentPermanent = "added", GemSocket = "added", GemSocketEnchantment = "added",
                     DisabledLine = "off", FlavorText = "off" }

-- Enum.TooltipDataLineType value -> what the reader calls it.
local function lineKinds()
    local types, out = Compat.Resolve("Enum.TooltipDataLineType"), {}
    if type(types) ~= "table" then return out end
    for name, kind in pairs(LINE_KINDS) do
        if types[name] ~= nil then out[types[name]] = kind end
    end
    return out
end

-- The client grays a line that does nothing for you: another specialization's stat, a bonus not reached.
local function isGray(color)
    color = plain(color, "table")
    if not color then return false end
    local r, g, b = plain(color.r, "number"), plain(color.g, "number"), plain(color.b, "number")
    return r ~= nil and g ~= nil and b ~= nil and r < 0.7 and same(r, g) and same(g, b)
end

local function isRed(color)
    color = plain(color, "table")
    if not color then return false end
    local r, g, b = plain(color.r, "number"), plain(color.g, "number"), plain(color.b, "number")
    return r ~= nil and g ~= nil and b ~= nil and r > 0.8 and g < 0.4 and b < 0.4
end

-- A "Classes:" or "Races:" line the client colors red because you are not on it. Assumed: the line carries
-- `requirementType`, as Blizzard_PerksProgramElements.lua reads it. Without it the item counts as usable.
local function isBarred(line)
    local kind = plain(line.requirementType, "number")
    if not kind then return false end
    local kinds = Compat.Resolve("Enum.TooltipDataUsageRequirementType")
    return type(kinds) == "table" and kinds.RaceClass == kind and isRed(line.leftColor)
end

local function itemLine(line, kinds)
    local kind = plain(line.type, "number")
    return { text = plain(line.leftText, "string") or "", right = plain(line.rightText, "string"),
             kind = kind and kinds[kind], gray = isGray(line.leftColor), barred = isBarred(line) }
end

-- "secret" when the line is one, or hides its text; false for no line at all.
local function lineState(line)
    if Compat.IsSecret(line) then return "secret" end
    if type(line) ~= "table" then return false end
    if Compat.IsSecret(line.leftText) or Compat.IsSecret(line.rightText) then return "secret" end
    return "plain"
end

function Compat.ItemLines(link)
    local got = answer("C_TooltipInfo.GetHyperlink", link)
    if not got then return nil end
    if Compat.IsSecret(got[1]) then return nil, "secret" end
    local lines = type(got[1]) == "table" and got[1].lines
    if Compat.IsSecret(lines) then return nil, "secret" end
    if type(lines) ~= "table" then return nil end
    local kinds, out = lineKinds(), {}
    for _, line in ipairs(lines) do
        local state = lineState(line)
        if state == "secret" then return nil, "secret" end
        if state then out[#out + 1] = itemLine(line, kinds) end
    end
    local waiting = Compat.Resolve("RETRIEVING_ITEM_INFO")
    if waiting ~= nil and out[1] and out[1].text == waiting then return nil, "pending" end
    return out
end

-- ── Your character (modules/Context.lua, modules/Converter.lua) ─────────────────────────────────
--
--   Compat.Read(kind, index, name, ...)   one plain return of a client function, or nil and "secret" when
--                                         the client hides it, nil alone when it has no such answer
--   Compat.WornLink(slot)                 the link of what you wear there, or nil and why
--   Compat.WeaponKind(link)               the item's class and subclass, from the link alone
--   Compat.Uniqueness(link)               { id, unique, category, limit }: whether you may wear one alone, or
--                                         only `limit` of its category; the fields the client has no answer for
--                                         are nil
--   Compat.TalentRanks()                  { [spell] = ranks } for the talents you have points in, or nil

--- @param kind string the type the return has to be
--- @param index number which return
function Compat.Read(kind, index, name, ...)
    local got = answer(name, ...)
    if not got then return nil end
    if Compat.IsSecret(got[index]) then return nil, "secret" end
    return plain(got[index], kind)
end

function Compat.WornLink(slot) return Compat.Read("string", 1, "GetInventoryItemLink", "player", slot) end

function Compat.WeaponKind(link)
    return Compat.Read("number", 6, "C_Item.GetItemInfoInstant", link), Compat.Read("number", 7, "C_Item.GetItemInfoInstant", link)
end

function Compat.Uniqueness(link)
    if type(link) ~= "string" then return {} end          -- a made-up item (modules/SampleItems.lua) is none of the client's
    local name = "C_Item.GetItemUniquenessByID"
    return { id = Compat.Read("number", 1, "C_Item.GetItemInfoInstant", link), unique = Compat.Read("boolean", 1, name, link),
             limit = Compat.Read("number", 3, name, link), category = Compat.Read("number", 4, name, link) }
end

local function member(t, key, kind) return t and plain(t[key], kind) or nil end

local function talentConfig()
    local id = Compat.Read("number", 1, "C_ClassTalents.GetActiveConfigID")
    if id then return id end
    local group = Compat.Read("number", 1, "C_SpecializationInfo.GetActiveSpecGroup")
    return group and Compat.Read("number", 1, "C_SpecializationInfo.GetCombatConfigIDForSpecGroup", group)
end

-- The spell and the ranks of one talent, or nil when you have no point in it.
local function talentOf(config, node)
    local info = Compat.Read("table", 1, "C_Traits.GetNodeInfo", config, node)
    local ranks = member(info, "activeRank", "number") or member(info, "ranksPurchased", "number") or 0
    if ranks <= 0 then return nil end
    local active = member(info, "activeEntry", "table")
    local entryID = member(active, "entryID", "number") or member(member(info, "entryIDs", "table"), 1, "number")
    local entry = entryID and Compat.Read("table", 1, "C_Traits.GetEntryInfo", config, entryID)
    local definitionID = member(entry, "definitionID", "number")
    local definition = definitionID and Compat.Read("table", 1, "C_Traits.GetDefinitionInfo", definitionID)
    return member(definition, "spellID", "number"), ranks
end

--- Walks the whole tree, so it is for a change of talents and never for each hover.
function Compat.TalentRanks()
    local config = talentConfig()
    local info = config and Compat.Read("table", 1, "C_Traits.GetConfigInfo", config)
    local trees = member(info, "treeIDs", "table")
    if not trees then return nil end
    local out = {}
    for _, tree in ipairs(trees) do
        for _, node in ipairs(Compat.Read("table", 1, "C_Traits.GetTreeNodes", tree) or {}) do
            local spell, ranks = talentOf(config, node)
            if spell then out[spell] = ranks end
        end
    end
    return out
end
