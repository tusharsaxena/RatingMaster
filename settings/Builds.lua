local _, NS = ...
-- settings/Builds.lua — the builds of your class, and the line of a page that picks one. A build is what your own lists
-- of stats and your own weights are kept under: a specialization on Retail, a talent tree on WoW Forever.
--
--   Builds.Own() -> build               yours right now
--   Builds.List(stored) -> { build, ... }   your class's, in the game's order. The class alone is in front while you have
--                                       neither specialization nor tree, and as long as `stored` has something for it
--   Builds.Picker() -> picker           picker:Get(stored) -> build; picker:Set(key). Yours until another is picked,
--                                       and yours again once that one is not your class's
--   Builds.Row(ctx, spec)               the dropdown and the button beside it
--
-- build = { key, name, class, own, ctx }. `ctx` is what defaults/StatLists.lua needs of a character, a copy of its own.
--
-- LOAD-BEARING: after settings/OptionsSetup.lua, and before the page files that make a picker at FILE SCOPE.

NS.Builds = {}
local Builds = NS.Builds
local H, L = NS.Helpers, NS.L

local NONE = {}
local MAIN = { ITEM_MOD_STRENGTH_SHORT = 1, ITEM_MOD_AGILITY_SHORT = 2, ITEM_MOD_INTELLECT_SHORT = 4 }

local function verdict() return LibStub and LibStub("LibKa0s-Verdict-1.0", true) or nil end

-- A specialization's or talent tree's name, in the client's language where it says it.
local function partName(lib, ctx, trees)
    local name
    if ctx.tree then name = trees[ctx.tree] elseif ctx.spec then name = lib and lib.Reads.SpecName(ctx.spec) end
    if name then return name end
    return ctx.tree and L["Talent tree %d"]:format(ctx.tree) or ctx.spec and L["Specialization %d"]:format(ctx.spec) or nil
end

local function build(ctx, lib, trees, own)
    local class = NS.Compat.Read("string", 1, "UnitClass", "player") or tostring(ctx.class)
    local part = partName(lib, ctx, trees)
    return { key = ctx.build, class = ctx.class, own = own, ctx = ctx,
             name = part and L["%s: %s"]:format(class, part) or class }
end

local function treeNames(lib) return lib and lib.Reads.TalentTreeNames() or NONE end

local function ownCtx()
    local me = NS.Context.Get()
    return { class = me.class, tree = me.tree, spec = me.spec, primary = me.primary, formulas = me.formulas, build = me.build }
end

function Builds.Own()
    local lib = verdict()
    return build(ownCtx(), lib, treeNames(lib), true)
end

-- The class's builds as contexts. The library's key is a specialization's id, or "MAGE:2" for a talent tree.
local function contexts(lib, me)
    local data, out = lib and lib.ClassData.ForClient(NS.Compat.ClientKey()), {}
    for i, key in ipairs(me.class and data and data.CLASS_SPECS[me.class] or NONE) do
        local ctx = { class = me.class, primary = MAIN[data.Spec(key).stat], formulas = me.formulas }
        if type(key) == "string" then
            ctx.tree, ctx.build = tonumber(key:match(":(%d+)$")), key
        else
            ctx.spec, ctx.build = key, me.class .. ":" .. key
        end
        out[i] = ctx
    end
    return out
end

function Builds.List(stored)
    local lib, me = verdict(), ownCtx()
    local trees, out, seen = treeNames(lib), {}, false
    for _, ctx in ipairs(contexts(lib, me)) do
        local own = ctx.build == me.build
        seen = seen or own
        out[#out + 1] = build(own and me or ctx, lib, trees, own)
    end
    if not seen then
        table.insert(out, 1, build(me, lib, trees, true))
    elseif stored and stored[me.class] ~= nil then
        table.insert(out, 1, build({ class = me.class, formulas = me.formulas, build = me.class }, lib, trees, false))
    end
    return out
end

function Builds.Picker()
    local picker, chosen = {}, nil
    function picker.Get(_, stored)
        local own
        for _, one in ipairs(Builds.List(stored)) do
            if one.key == chosen then return one end
            own = one.own and one or own
        end
        chosen = nil
        return own
    end
    function picker.Set(_, key) chosen = key ~= Builds.Own().key and key or nil end
    return picker
end

-- ── The line of a page ────────────────────────────────────────────────────────────────────────

local function choices(stored)
    local text, order = {}, {}
    for i, one in ipairs(Builds.List(stored)) do
        local edited = NS.StatLists.Yours(stored, one.ctx) ~= nil
        local note = one.own and edited and L["%s (chosen for you, edited)"] or one.own and L["%s (chosen for you)"]
            or edited and L["%s (edited)"] or "%s"
        text[one.key], order[i] = note:format(one.name), one.key
    end
    return text, order
end

local function dropdown(spec)
    return { make = function(ctx, into, width)
        local box = H.AceGUI:Create("Dropdown")
        box:SetLabel(spec.label)
        box:SetRelativeWidth(width)
        local function fill()
            box:SetList(choices(spec.stored()))
            box:SetValue(spec.shown().key)
        end
        fill()
        box:SetCallback("OnValueChanged", function(_, _, key)
            spec.picker:Set(key)
            H.RefreshPanel(ctx, true)
        end)
        H.AttachTooltip(box, spec.label, spec.desc)
        ctx.refreshers[#ctx.refreshers + 1] = fill
        into:AddChild(box)
    end }
end

local function button(spec)
    return { make = function(ctx, into)
        local press = H.AceGUI:Create("Button")
        press:SetText(spec.button)
        press:SetRelativeWidth(H.BUTTON_PAIR_REL or 0.48)
        local function idle() press:SetDisabled(NS.StatLists.Yours(spec.stored(), spec.shown().ctx) == nil) end
        idle()
        press:SetCallback("OnClick", function() spec.press(spec.shown()) end)
        H.AttachTooltip(press, spec.button, spec.buttonDesc)
        ctx.refreshers[#ctx.refreshers + 1] = idle
        into:AddChild(press)
    end }
end

--- @param ctx table   the page
--- @param spec table  { picker, label, desc, stored = fn -> the map kept by build, shown = fn -> build, button, buttonDesc,
---                    press = fn(build) }. The button is off while the map has nothing for the build shown
function Builds.Row(ctx, spec) H.RenderGrid(ctx, { dropdown(spec), button(spec) }) end

-- ── Asking first ──────────────────────────────────────────────────────────────────────────────

--- What a build loses when what was made for it goes, as the end of the question about it.
function Builds.Loses(stored, one)
    if stored[one.key] == nil then
        return " " .. L["It uses what you set before your first talent point. That stays, for your other talent trees."]
    end
    if one.ctx.formulas and one.key == one.class then
        return " " .. L["What you set is lost, also for every talent tree that uses it."]
    end
    return " " .. L["What you set for it is lost."]
end

--- A question before something you made is thrown away, refused in a fight when asked and again when answered.
--- @param name string    the StaticPopup's key
--- @param scope string   the page's key, for the refusal's line
--- @param text string
--- @param act function   fn(data), on Yes
--- @return function ask  fn(word, data, more): `word` and `more` fill the text's two %s
function Builds.Question(name, scope, text, act)
    local function refused() return type(H.RefuseInCombat) == "function" and H.RefuseInCombat("reset", scope) == true end
    StaticPopupDialogs[name] = {
        text = text, button1 = YES, button2 = NO, timeout = 0, whileDead = true, hideOnEscape = true,
        OnAccept = function(_, data) if not refused() then act(data) end end,
    }
    return function(word, data, more) if not refused() then StaticPopup_Show(name, word, more, data) end end
end
