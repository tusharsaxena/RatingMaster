local addonName, NS = ...
-- modules/TipBlock.lua — draws a view (modules/TipView.lua) under a tooltip's own lines, on LibKa0s-TooltipBlock-1.0:
-- its header, its rows in the skin's colors and the tooltip's own font, and its keeping of what is hung.
--
--   TipBlock.Draw(tip, view) -> whether anything was written
--   TipBlock.Block                the library's block; nil without the library, and then nothing is drawn
--
-- HUNG REGIONS. A row of the library has two sides. The column between them, the badge, the bars and the words
-- "Gain" and "Lose" are font strings and textures of the tooltip's own, made on first use and kept, hung on the line
-- at a fixed width. Nothing is measured: a tooltip that shows something hidden answers a secret width. The library
-- takes down in the next frame what a new fill did not claim again.
--
-- A repeat hover sets nothing that has not moved, and nothing here makes garbage then.

NS.TipBlock = {}
local TipBlock = NS.TipBlock

local TB = LibStub and LibStub("LibKa0s-TooltipBlock-1.0", true)
local Skin = LibStub and LibStub("LibKa0s-Skin-1.0", true)

-- One hover asks for the same few colors some forty times, so the skin is asked for each once and says when they change.
local colors = {}
if NS.Skin.OnLooksChanged then NS.Skin.OnLooksChanged(function() colors = {} end) end

local function colorOf(token)
    if token == nil then return nil end
    local c = colors[token]
    if not c then
        c = { Skin:Color(addonName, token) }
        colors[token] = c
    end
    return c[1], c[2], c[3], c[4]
end

local block = TB and TB.NewBlock({ name = addonName, owner = addonName, colorOf = Skin and colorOf or nil,
    perf = NS.Perf, perfKey = "itemTip" })
TipBlock.Block = block

local WHITE = "Interface\\Buttons\\WHITE8X8"
local HEADER, ROWS = {}, {}
local BAR_HEIGHT, AXIS_HEIGHT = 9, 14
local BADGE_SIZE, BADGE_HEIGHT, INK = 11, 17, 0.16      -- points, height, and how much of its color the words keep

-- [tooltip] = { text = { font strings }, bar = { textures }, axis = { textures } }, and how many this fill has taken.
local kept = setmetatable({}, { __mode = "k" })

local function poolOf(tip)
    local pool = kept[tip]
    if not pool then
        pool = { text = {}, bar = {}, axis = {} }
        kept[tip] = pool
    end
    pool.texts, pool.bars = 0, 0
    return pool
end

-- ── The parts, each set again only when it moved ──────────────────────────────────────────────

local function setWords(fs, words, width, justify)
    if fs.rtmWidth ~= width then
        fs:SetWidth(width)
        fs.rtmWidth = width
    end
    if fs.rtmJustify ~= justify then
        fs:SetJustifyH(justify)
        fs.rtmJustify = justify
    end
    if fs.rtmText ~= words.text then
        fs:SetText(words.text)
        fs.rtmText = words.text
    end
    local r, g, b = block:Color(words.token)
    if r then fs:SetTextColor(r, g, b) end
end

-- In the font the line's own text has now, whichever addon chose it.
local function sameFont(fs, line)
    local font = line and line:GetFontObject()
    if font and fs.rtmFont ~= font then
        fs:SetFontObject(font)
        fs.rtmFont = font
    end
end

local function nextString(tip, pool)
    pool.texts = pool.texts + 1
    local fs = pool.text[pool.texts]
    if not fs then
        fs = tip:CreateFontString(nil, "OVERLAY", "GameTooltipText")
        fs:SetWordWrap(false)
        pool.text[pool.texts] = fs
    end
    return fs
end

local MID = { side = "right", point = "RIGHT", x = 0 }
local LABEL = { point = "LEFT" }

local function drawMid(tip, pool, at, words, geometry)
    local fs = nextString(tip, pool)
    sameFont(fs, NS.TipLines.Right(tip, at))
    setWords(fs, words, geometry.mid, "RIGHT")
    MID.x = -geometry.change
    block:Hang(tip, at, fs, MID)
end

local function drawLabel(tip, pool, at, words, geometry)
    local fs = nextString(tip, pool)
    sameFont(fs, NS.TipLines.Left(tip, at))
    setWords(fs, words, geometry.label, "LEFT")
    block:Hang(tip, at, fs, LABEL)
end

-- ── Bars ──────────────────────────────────────────────────────────────────────────────────────

local AXIS = { side = "right", point = "CENTER", relPoint = "RIGHT", x = 0 }
local MORE = { side = "right", point = "LEFT", relPoint = "RIGHT", x = 0 }
local LESS = { side = "right", point = "RIGHT", relPoint = "RIGHT", x = 0 }

local function barAt(tip, pool)
    pool.bars = pool.bars + 1
    local n = pool.bars
    if not pool.bar[n] then
        pool.bar[n], pool.axis[n] = tip:CreateTexture(nil, "ARTWORK"), tip:CreateTexture(nil, "BORDER")
        pool.axis[n]:SetTexture(WHITE)
        pool.axis[n]:SetSize(1, AXIS_HEIGHT)
    end
    return pool.bar[n], pool.axis[n]
end

local function paintBar(bar, token)
    local r, g, b = block:Color(token)
    if not r or (bar.rtmR == r and bar.rtmG == g and bar.rtmB == b) then return end
    bar:SetTexture(WHITE)
    bar:SetVertexColor(r, g, b)
    if NS.Skin.BarTexture then NS.Skin.BarTexture(bar, r, g, b, 1) end          -- the skin's own, where it has one
    bar.rtmR, bar.rtmG, bar.rtmB = r, g, b
end

local function drawBar(tip, pool, at, line, geometry)
    local bar, axis = barAt(tip, pool)
    local middle = -(geometry.change + geometry.bar / 2)
    AXIS.x = middle
    local r, g, b = block:Color("gtip.muted")
    if r then axis:SetVertexColor(r, g, b) end
    block:Hang(tip, at, axis, AXIS)
    if line.bar == 0 then return bar:Hide() end
    local width = math.max(1, math.floor(math.abs(line.bar) * geometry.bar / 2 + 0.5))
    if bar.rtmWidth ~= width then
        bar:SetSize(width, BAR_HEIGHT)
        bar.rtmWidth = width
    end
    paintBar(bar, line.barToken)
    local side = line.bar > 0 and MORE or LESS
    side.x = middle
    block:Hang(tip, at, bar, side)
end

-- ── The badge ─────────────────────────────────────────────────────────────────────────────────

local badgeFont                                          -- one for every tooltip; false where the client makes none

-- The tooltip's own face without its shadow, which would blur dark words on a light badge.
local function fontOfBadge()
    if badgeFont == nil then badgeFont = CreateFont and CreateFont(addonName .. "BadgeFont") or false end
    local from = badgeFont and GameTooltipText
    local face = from and from:GetFont()
    if type(face) ~= "string" or badgeFont.rtmFace == face then return badgeFont end
    badgeFont:SetFont(face, BADGE_SIZE, "")
    badgeFont:SetShadowOffset(0, 0)
    badgeFont.rtmFace = face
    return badgeFont
end

-- The library's rounded square, its corners kept whole at any size; a plain one where the client cannot.
local function artOfBadge(tip)
    local art = tip:CreateTexture(nil, "ARTWORK")
    local path = type(art.SetTextureSliceMargins) == "function" and NS.MediaBackground("Ka0s Glass")
    art:SetTexture(path or WHITE)
    if path then art:SetTextureSliceMargins(8, 8, 8, 8) end
    return art
end

local ON_RIGHT = { side = "right", point = "RIGHT" }

local function drawBadge(tip, pool, at, badge)
    if not pool.badge then
        pool.badge, pool.badgeArt = tip:CreateFontString(nil, "OVERLAY", "GameTooltipText"), artOfBadge(tip)
        pool.badge:SetWordWrap(false)
    end
    local words, art = pool.badge, pool.badgeArt
    local font = fontOfBadge()
    if font and words.rtmFont ~= font then
        words:SetFontObject(font)
        words.rtmFont = font
    end
    setWords(words, badge, badge.width, "CENTER")
    if art.rtmWidth ~= badge.width then
        art:SetSize(badge.width, BADGE_HEIGHT)
        art.rtmWidth = badge.width
    end
    local r, g, b = block:Color(badge.token)
    if r then
        art:SetVertexColor(r, g, b)
        words:SetTextColor(r * INK, g * INK, b * INK)
    end
    block:Hang(tip, at, art, ON_RIGHT)
    block:Hang(tip, at, words, ON_RIGHT)
end

-- What the last fill used and this one does not, off now: the library would take it down a frame later.
local function hideRest(pool, badge)
    if pool.badge and not badge then
        pool.badge:Hide()
        pool.badgeArt:Hide()
    end
    for i = pool.texts + 1, #pool.text do pool.text[i]:Hide() end
    for i = pool.bars + 1, #pool.bar do
        pool.bar[i]:Hide()
        pool.axis[i]:Hide()
    end
end

-- ── The whole ─────────────────────────────────────────────────────────────────────────────────

-- The spacer with the separator on it, for a block whose heading is switched off.
local function drawRule(tip)
    tip:AddLine(" ")
    local at = TB.NumLines(tip)
    if at then block:Separator(tip, at, HEADER) end
end

local function hangAll(tip, view, first)
    local pool, geometry = poolOf(tip), view.geometry
    for i, line in ipairs(view.lines) do
        local at = first + i - 1
        if line.mid then drawMid(tip, pool, at, line.mid, geometry) end
        if line.label then drawLabel(tip, pool, at, line.label, geometry) end
        if line.bar then drawBar(tip, pool, at, line, geometry) end
    end
    hideRest(pool, view.badge)
    return pool
end

--- @return boolean drawn
function TipBlock.Draw(tip, view)
    if not block or not TB.Writable(tip) then return false end
    local titleAt
    if view.title then
        local first
        first, titleAt = block:Header(tip, view.title, view.badgeRoom, HEADER)
        if not first then return false end
    else
        drawRule(tip)
    end
    local first = block:AppendRoles(tip, view.lines, ROWS)
    -- Without a plain line count the library writes the lines and no more: nothing can be hung then.
    if type(first) ~= "number" then return first == true end
    local pool = hangAll(tip, view, first)
    if view.badge then drawBadge(tip, pool, titleAt or first, view.badge) end
    return true
end