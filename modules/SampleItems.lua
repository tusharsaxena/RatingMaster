local _, NS = ...
-- modules/SampleItems.lua — the made-up items of the live preview (modules/Preview.lua), and what they come to.
--
--   SampleItems.List()                 { { key, label }, ... } in the order of the buttons
--   SampleItems.Answer(key, profile) -> answer, example
--     answer     modules/Answer.lua's, its item with `shown` besides: the lines a tooltip would have,
--                { { text, token, wrap }, ... }
--     example    whether the upgrade figure is from the example weights below instead of a source of yours
--
-- OURS, NOT THE GAME'S. No item here exists. An item's `link` is a table of its own and never a string, so nothing that
-- reads an item can hand one to the client: every such read in NS.Compat asks for a string first.
--
-- NO RESULT IS WRITTEN HERE. A sample is points on lines, as an item prints them. The converter, the comparer, the
-- scorer and the text work the rest out for your character, as they do for a real item. Only what you wear is made up
-- too, in a copy of your character: yours is never written to.
--
-- FOR EVERY CLASS. The points are what your class and build is played for, by its automatic list (defaults/StatLists.lua),
-- not by the one you edited: taking a stat off your list has to show it go.

NS.SampleItems = {}
local SampleItems = NS.SampleItems
local L = NS.L

local WEAPON, ARMOR = 2, 4                               -- Enum.ItemClass
local RETAIL_SIZE = 4                                    -- its items print larger numbers

-- ── The items ─────────────────────────────────────────────────────────────────────────────────
-- A line is { a name of namesFor's, points }. `set` is { active or not, line }, `says` an effect nobody counts, `use` one that
-- raises a stat for a while: { line, seconds, minutes of cooldown }.

local PROC = L["Equip: Your attacks and spells sometimes shield you for 8 sec."]
local USE = L["Use: You move faster for 10 sec."]

local WORN_CHEST = { name = L["Worn chest"], quality = 2, loc = "INVTYPE_CHEST", { "armor", 104 }, { "main", 17 }, { "stamina", 16 }, { "power", 11 },
    { "haste", 10 }, of = { id = "worn", worn = 2, total = 8 }, set = { true, { "stamina", 12 } } }

local SAMPLES = {
    { key = "chest", label = L["Chest"], loc = "INVTYPE_CHEST", { "armor", 118 }, { "main", 21 }, { "stamina", 14 }, { "power", 18 },
      { "crit", 14 }, of = { id = "new", worn = 0, total = 5 }, set = { false, { "stamina", 30 } }, says = { "proc", PROC },
      worn = { [5] = WORN_CHEST } },
    { key = "ring", label = L["Ring"], loc = "INVTYPE_FINGER", { "main", 10 }, { "stamina", 8 }, { "crit", 12 },
      worn = { [11] = { name = L["First worn ring"], quality = 2, loc = "INVTYPE_FINGER", { "main", 6 }, { "stamina", 7 }, { "crit", 8 } },
               [12] = { name = L["Second worn ring"], quality = 3, loc = "INVTYPE_FINGER", { "main", 14 }, { "stamina", 9 }, { "haste", 14 },
                        use = { { "power", 60 }, 15, 1.5 } } } },
    { key = "twoHand", label = L["Two-hander"], loc = "INVTYPE_2HWEAPON", class = WEAPON, { "dps", 52.4 }, { "pace", 3.2 },
      { "main", 24 }, { "stamina", 15 },
      worn = { [16] = { name = L["Worn weapon"], quality = 3, loc = "INVTYPE_WEAPONMAINHAND", class = WEAPON, { "dps", 41.3 },
                        { "pace", 1.8 }, { "main", 14 }, { "stamina", 9 }, { "power", 20 } },
               [17] = { name = L["Worn off hand"], quality = 2, loc = "INVTYPE_HOLDABLE", { "main", 12 }, { "stamina", 8 }, { "crit", 14 } } } },
    { key = "trinket", label = L["Trinket"], loc = "INVTYPE_TRINKET", { "power", 26 }, { "hit", 10 }, says = { "use", USE }, use = { { "power", 120 }, 20, 2 }, worn = {} },
    { key = "cloak", label = L["Cloak"], loc = "INVTYPE_CLOAK", { "armor", 40 }, { "main", 8 }, { "stamina", 9 }, { "crit", 6 },
      worn = { [15] = { name = L["Worn cloak"], quality = 2, loc = "INVTYPE_CLOAK", { "armor", 40 }, { "main", 8 }, { "stamina", 9 }, { "crit", 6 } } } },
    { key = "worn", label = L["Worn"], is = 5, worn = { [5] = WORN_CHEST } },
}
local byKey = {}
for _, def in ipairs(SAMPLES) do byKey[def.key] = def end

function SampleItems.List()
    local out = {}
    for i, def in ipairs(SAMPLES) do out[i] = { key = def.key, label = def.label } end
    return out
end

-- What one point of a line is worth where you have no weights: enough to tell the samples apart, and nobody's advice.
local EXAMPLE = { main = 1, stamina = 0.5, power = 0.7, crit = 0.5, hit = 0.5, haste = 0.5, dps = 0.5, armor = 0.05 }

-- ── What a line gives this character ──────────────────────────────────────────────────────────

local function played(ctx)
    local out = {}
    for _, entry in ipairs(NS.StatLists.Default(ctx)) do
        if entry.when == "always" then out[entry.key] = true end
    end
    return out
end

local ATTACKS = { "attackPower", "rangedAttackPower" }
local SPELLS = { "spellDamage", "healing" }
local BY_AGILITY = { HUNTER = true, ROGUE = true }

local function mainOf(ctx, list, spells)
    for _, key in ipairs({ "strength", "agility", "intellect" }) do
        if list[key] then return key end                                       -- Retail's lists name it
    end
    return spells and "intellect" or BY_AGILITY[ctx.class] and "agility" or "strength"
end

-- A line's name -> the catalog keys its points go to. The first is the one its text names.
local function namesFor(ctx)
    local list = played(ctx)
    local spells = list.spellDamage or list.healing or list.intellect or false
    local retail = ctx.formulas == nil
    local power = retail and { "mastery" } or list.defense and { "defense" } or spells and SPELLS or ATTACKS
    return { main = { mainOf(ctx, list, spells) }, stamina = { "stamina" }, armor = { "armor" }, power = power,
             crit = { "crit", "rangedCrit", "spellCrit" }, haste = { "haste", "spellHaste" },
             hit = retail and { "versatility" } or { "hit", "rangedHit", "spellHit" },
             dps = { "weaponDps" }, pace = { "weaponSpeed" } }
end

local function givesOf(run, line)
    local out, amount = {}, line[2] * (run.ctx.formulas == nil and line[1] ~= "pace" and RETAIL_SIZE or 1)
    for _, key in ipairs(run.names[line[1]]) do
        if NS.Catalog.Has(key) then out[#out + 1] = { key, amount } end
    end
    return out
end

local function wordsOf(run, line, gives)
    local key, amount = gives[1][1], NS.TipText.Plain(gives[1][2])
    if line[1] == "dps" then return L["%s damage per second"]:format(amount) end
    if line[1] == "pace" then return L["Speed %s"]:format(("%.2f"):format(gives[1][2])) end
    local label = run.names[line[1]] == SPELLS and L["Spell power"] or NS.Catalog.Get(key).label
    if NS.Catalog.Get(key).rating then return L["+%s %s rating"]:format(amount, label) end
    return L["+%s %s"]:format(amount, label)
end

-- ── An item, as the reader would have read it ─────────────────────────────────────────────────

local function addLine(item, text, token, wrap) item.shown[#item.shown + 1] = { text = text, token = token, wrap = wrap } end

local function addSet(run, item, def)
    local active, line = def.set[1], def.set[2]
    local gives = givesOf(run, line)
    local words = wordsOf(run, line, gives)
    local text = active and L["Set: %s"]:format(words) or L["(%d) Set: %s"]:format(2, words)
    item.set = def.of
    item.lines[text] = { gives = gives, words = words, set = active and "active" or "inactive" }
    item.uncounted[#item.uncounted + 1] = { kind = "set", text = text, active = active }
    addLine(item, text, active and "sem.good" or "gtip.muted")
end

local function addUse(run, item, def)
    local line, seconds, minutes = def.use[1], def.use[2], def.use[3]
    local gives = givesOf(run, line)
    local text = L["Use: %s for %d sec. (%s Min Cooldown)"]:format(wordsOf(run, line, gives), seconds, minutes)
    item.use = { stats = {}, seconds = seconds, cooldown = minutes * 60, share = seconds / (minutes * 60) }
    for _, give in ipairs(gives) do item.use.stats[give[1]] = give[2] end
    item.lines[text] = { gives = gives, words = text, set = "use" }
    addLine(item, text, "sem.good", true)
end

local function itemOf(run, def)
    local item = { link = {}, name = def.name or L["Sample: %s"]:format(def.label), quality = def.quality, equipLoc = def.loc, classID = def.class or ARMOR,
                   stats = {}, uncounted = {}, lines = {}, shown = {} }
    for _, line in ipairs(def) do
        local gives = givesOf(run, line)
        for _, give in ipairs(gives) do item.stats[give[1]] = give[2] end
        local words = wordsOf(run, line, gives)
        item.lines[words] = { gives = gives, words = words }
        addLine(item, words, "gtip.value")
    end
    if def.says then
        item.uncounted[1] = { kind = def.says[1], text = def.says[2] }
        addLine(item, def.says[2], "sem.good", true)
    end
    if def.use then addUse(run, item, def) end
    if def.set then addSet(run, item, def) end
    return item
end

-- ── The upgrade figure ────────────────────────────────────────────────────────────────────────

local function exampleWeights(run, cfg)
    local out = {}
    for name, worth in pairs(EXAMPLE) do out[run.names[name][1]] = worth end
    return { source = "weights", useEffects = cfg.useEffects, weights = { [run.ctx.build] = out } }
end

-- Pawn is never asked about a sample: it could only look one up in the game.
local function scoring(run, cfg)
    if cfg.source == "off" or cfg.source == "weights" then return cfg, false end
    local own = NS.StatLists.Yours(cfg.weights, run.ctx)
    if cfg.source == "auto" and own and next(own) and not NS.Compat.PawnLoaded() then
        return { source = "weights", useEffects = cfg.useEffects, weights = cfg.weights }, false
    end
    return exampleWeights(run, cfg), true
end

-- ── The whole ─────────────────────────────────────────────────────────────────────────────────

-- Your character with the sample's items on and both hands free for any weapon.
local function wearing(run, def)
    local ctx, worn = {}, {}
    for key, value in pairs(run.ctx) do ctx[key] = value end
    ctx.worn, ctx.skills, ctx.dualWield, ctx.titansGrip = {}, {}, false, false
    for slot, one in pairs(def.worn) do
        worn[slot] = itemOf(run, one)
        ctx.worn[slot] = worn[slot].link
    end
    return ctx, worn
end

--- @return table answer, boolean example
function SampleItems.Answer(key, profile)
    local def = byKey[key]
    local mine = NS.Context.Get()
    local run = { ctx = mine, names = namesFor(mine) }
    local ctx, worn = wearing(run, def)
    local item = def.is and worn[def.is] or itemOf(run, def)
    local cfg, example = scoring(run, profile.upgrade)
    local answer = NS.Answer.Make(item, worn, ctx, function(one, off) return (NS.Score.Upgrade(one, off, cfg, ctx, true)) end)
    return answer, example and answer.comparison.mode ~= "worn"
end
