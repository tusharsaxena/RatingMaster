-- tests/mock_tooltip.lua — a stand-in for the client's item tooltips and TooltipDataProcessor. The kit models no
-- tooltip data processor, so this addon keeps its own, after Search Master's.
--
--   local Tip = dofile("tests/mock_tooltip.lua")
--   character(client, { change = function(m) tips = Tip.install(m) end })
--   local tip = tips.tooltip("GameTooltip")     a named tooltip, a global as the client's. The game's own two are there
--                                               from the start, since a hook is put on them then
--   tips.show(tip, link)                        cleared, shown, its lines written, then every Item callback. The lines are
--                                               "Item" and tips.lines[link]'s: strings, or tables whose first is the text
--                                               and the post-hooks on its ProcessInfo
--   tips.repost(tip, link)                      the callbacks again without a clear
--   tips.texts(tip)                             its lines, "left | right"
--   Tip.new(m, name, parent)                    a tooltip an addon makes with CreateFrame
--   tips.hung(tip)                              the font strings and textures on show, each { kind, line, side, ... }
--
-- What is modeled is what modules/TipBlock.lua and LibKa0s-TooltipBlock-1.0 use: the lines, their global font strings,
-- the strings and textures made on the tooltip, the owner, the clear and the refresh.
local Tip = {}

local LINE_FONT = { size = 12 }
function LINE_FONT.GetFont(self) return "Fonts\\FRIZQT__.TTF", self.size, "" end
function LINE_FONT.GetShadowOffset() return 1, -1 end
function LINE_FONT.GetShadowColor() return 0, 0, 0, 1 end
function LINE_FONT.GetJustifyH() return "LEFT" end
Tip.LINE_FONT = LINE_FONT

local function newRegion(kind)
    local r = { kind = kind, shown = true, writes = 0 }
    function r:SetPoint(point, to, relPoint, x, y) self.point, self.to, self.relPoint, self.x, self.y = point, to, relPoint, x, y end
    function r:ClearAllPoints() self.to = nil end
    function r:Show() self.shown = true end
    function r:Hide() self.shown = false end
    function r:IsShown() return self.shown end
    function r:SetWidth(w) self.w = w end
    function r:SetSize(w, h) self.w, self.h = w, h end
    function r:SetHeight(h) self.h = h end
    function r:SetText(v) self.text, self.writes = v, self.writes + 1 end
    local color = {}                       -- one table kept: a hover's own garbage is what a case measures
    function r:SetTextColor(cr, cg, cb) color[1], color[2], color[3], self.color = cr, cg, cb, color end
    r.SetVertexColor = r.SetTextColor
    function r:GetVertexColor() local c = self.color or { 1, 1, 1 } return c[1], c[2], c[3], 1 end
    function r:SetTexture(path) self.texture = path end
    function r:SetTextureSliceMargins(...) self.slice = { ... } end
    function r:SetFontObject(font) self.font = font end
    function r:SetJustifyH(v) self.justify = v end
    function r:SetAlpha(a) self.alpha = a end
    for _, name in ipairs({ "SetWordWrap", "SetColorTexture", "SetTexCoord", "SetSnapToPixelGrid", "SetTexelSnappingBias" }) do
        r[name] = function() end
    end
    return r
end

local function newFont(name)
    local f = { name = name }
    function f:SetFont(face, size, flags) self.face, self.size, self.flags = face, size, flags end
    function f:GetFont() return self.face, self.size, self.flags end
    function f:SetFontObject(o) self.face, self.size, self.flags = o:GetFont() end
    function f:GetName() return self.name end
    for _, call in ipairs({ "SetShadowOffset", "SetShadowColor", "SetJustifyH" }) do f[call] = function() end end
    f.GetShadowOffset, f.GetShadowColor, f.GetJustifyH = LINE_FONT.GetShadowOffset, LINE_FONT.GetShadowColor, LINE_FONT.GetJustifyH
    return f
end

local function lineStrings(m, tip, n)
    for _, side in ipairs({ "Left", "Right" }) do
        local key = tip.name .. "Text" .. side .. n
        if not m[key] then
            local fs = { line = n, side = side:lower(), object = LINE_FONT }
            function fs:GetFontObject() return self.object end
            function fs:SetFontObject(o) self.object = o end
            function fs:GetFont() return self.object:GetFont() end
            function fs:SetText(v) tip.lines[n][self.side], tip.sets = v, tip.sets + 1 end
            function fs:GetText() return tip.lines[n] and tip.lines[n][self.side] end
            m[key] = fs
        end
    end
end

local function newTooltip(m, name)
    local tip = m.__stubFrame()
    tip.name, tip.lines, tip.regions, tip.shows, tip.refreshes, tip.sets = name, {}, {}, 0, 0, 0
    function tip:GetName() return self.name end
    function tip:IsForbidden() return self.forbidden == true end
    tip.HasScript = function() return true end
    function tip:GetOwner() return self.owner end
    function tip:NumLines() return #self.lines end
    function tip:AddLine(left, r, g, b, wrap)
        self.lines[#self.lines + 1] = { left = left, color = { r, g, b }, wrap = wrap }
        lineStrings(m, self, #self.lines)
    end
    function tip:AddDoubleLine(left, right, r, g, b, rr, rg, rb)
        self.lines[#self.lines + 1] = { left = left, right = right, color = { r, g, b }, rightColor = { rr, rg, rb } }
        lineStrings(m, self, #self.lines)
    end
    function tip:ClearLines() self.lines = {} self:__fire("OnTooltipCleared") end
    function tip:Show() self.open, self.shows = true, self.shows + 1 end
    function tip:Hide() if self.open then self.open = false self:__fire("OnHide") end end
    function tip:IsShown() return self.open == true end
    function tip:GetItem() if self.open and self.link then return "Item", self.link end end
    function tip:CreateTexture() local r = newRegion("texture") self.regions[#self.regions + 1] = r return r end
    function tip:CreateFontString() local r = newRegion("string") self.regions[#self.regions + 1] = r return r end
    m[name] = tip
    return tip
end

function Tip.new(m, name, parent)
    local tip = newTooltip(m, name)
    function tip.GetParent() return parent end
    function tip:SetOwner(owner) self.owner = owner self:ClearLines() end
    return tip
end

function Tip.install(m)
    local h, posts = { lines = {} }, {}
    m.Enum = m.Enum or {}
    m.Enum.TooltipDataType = { Item = 0 }
    m.TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) posts[#posts + 1] = fn end }
    m.CreateFont = function(name) m[name] = newFont(name) return m[name] end
    m.GameTooltipText = LINE_FONT

    -- A frame an addon makes on a tooltip is one of its regions; `text` is what the font string in it says.
    local create = m.CreateFrame
    m.CreateFrame = function(kind, name, parent, ...)
        if kind ~= "Frame" or type(parent) ~= "table" or not rawget(parent, "regions") then return create(kind, name, parent, ...) end
        local f = newRegion("frame")
        f.parts = {}
        local function part(k) local r = newRegion(k) f.parts[#f.parts + 1] = r return r end
        function f.CreateTexture() return part("texture") end
        function f:CreateFontString() self.words = part("string") return self.words end
        parent.regions[#parent.regions + 1] = f
        return f
    end

    local own = {}
    local function make(name)
        local tip = newTooltip(m, name)
        tip.ProcessInfo = function() end
        function tip:RefreshData() self.refreshes = self.refreshes + 1 h.show(self, self.link) end
        return tip
    end
    for _, name in ipairs({ "GameTooltip", "ItemRefTooltip" }) do own[name] = make(name) end
    function h.tooltip(name) return own[name] or make(name) end
    -- `h.recolor(text)`: another addon whose item callback runs before ours and writes the lines anew.
    function h.repost(tip, link, data)
        if h.recolor then
            for _, line in ipairs(tip.lines) do line.left = h.recolor(line.left) or line.left end
        end
        for _, fn in ipairs(posts) do fn(tip, data or { type = 0, id = 1, hyperlink = link }) end
    end
    function h.show(tip, link, data)
        tip.link = link
        tip:ClearLines()
        tip:Show()
        tip:AddLine("Item")
        for _, line in ipairs(h.lines[link] or {}) do tip:AddLine(type(line) == "table" and rawget(line, 1) or line) end
        h.repost(tip, link, data)
        m.__fireHooks({ target = tip, name = "ProcessInfo" }, tip, { getterName = "GetHyperlink" })
    end
    function h.texts(tip)
        local out = {}
        for i, line in ipairs(tip.lines) do out[i] = line.right and line.left .. " | " .. line.right or line.left end
        return out
    end
    function h.hung(tip)
        local out = {}
        for _, r in ipairs(tip.regions) do if r.shown and r.to then out[#out + 1] = r end end
        return out
    end
    return h
end

return Tip
