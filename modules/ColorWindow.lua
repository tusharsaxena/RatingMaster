local addonName, NS = ...
-- modules/ColorWindow.lua — the window that asks who colors the stats, Rating Master or EllesmereUI, and then says where
-- EllesmereUI's own coloring is turned off. When it is asked is modules/ColorQuestion.lua's.
--
--   ColorWindow.Show(step)     1 the question, 2 the steps (also from the Stat colors page)
--   ColorWindow.Hide(quiet)    `quiet`: at once, and no answer
--   ColorWindow.Step()         the step on screen, nil for none
--   ColorWindow.Frame()        the window once it was built, for the suites
--
-- CLOSING the question (its close mark, Escape) counts as asked and leaves the choice as it was, Rating Master unless the
-- player chose. Hiding the whole interface hides the window with it and is no answer: its own shown flag stays.
--
-- A standalone window (standalone-windows) in the dialogs' layer, dragged by its title bar; each time it opens in the middle.

NS.ColorWindow = {}
local ColorWindow = NS.ColorWindow
local C, Compat = NS.Constants, NS.Compat
local L = NS.L

local NAME = addonName .. "StatColorsWindow"
local WIDTH, PAD, GAP = 420, 14, 10
local INNER = WIDTH - 2 * PAD
local CHOICE_H, BUTTON_W, BUTTON_H = 74, 120, 24
local READ_EVERY = 0.5                                   -- seconds between two looks at EllesmereUI's setting

local frame, step, reading
local asking, quiet = false, false                       -- the question is up unanswered; this hide is ours

-- ── The steps' live line ──────────────────────────────────────────────────────────────────────

local function readTheirs()
    local on = Compat.EllesmereColors()
    frame.live:SetText(on and L["Color Stats is on."] or L["Color Stats is off."])
    NS.Skin.Text(frame.live, on and "text.muted" or "sem.good")
end

local function stopReading()
    if reading then NS.addon:CancelTimer(reading) end
    reading = nil
end

local function startReading()
    stopReading()
    if step ~= 2 then return end
    readTheirs()
    reading = NS.addon:ScheduleRepeatingTimer(readTheirs, READ_EVERY)
end

-- ── Opening and closing ───────────────────────────────────────────────────────────────────────

local function unanswered()
    if not asking then return end
    asking = false
    NS.ColorQuestion.Answer()
end

local function close()
    unanswered()
    step = nil
    stopReading()
    NS.FadeHide(frame)
end

local function onHide()
    stopReading()
    if frame:IsShown() then return end                   -- the interface went, not the window
    if not quiet then unanswered() end
    asking, step = false, nil
end

-- The heights of the words differ by language and font, so the window is as high as what is on it.
local function fit()
    local page = frame.pages[step]
    if not page then return end
    local height = 0
    for _, part in ipairs(page.parts) do
        local _, tall = Compat.FrameSize(part)
        height = height + (tall or 0) + GAP
    end
    frame:SetHeight(frame.titleHeight + 1 + 2 * PAD + height - GAP)
end

local function turnTo(to)
    step = to
    for i, page in ipairs(frame.pages) do page:SetShown(i == to) end
    fit()
    startReading()
end

local function choose(source)
    frame.choice = source
    for name, button in pairs(frame.choices) do NS.Skin.SetTabSelection(button, name == source) end
end

local function go()
    if not asking then return end                        -- a second press while the window fades
    asking = false
    NS.ColorQuestion.Answer(frame.choice)
    if frame.choice == "ratingmaster" then turnTo(2) else close() end
end

-- ── What is on it ─────────────────────────────────────────────────────────────────────────────

-- One part under the last of its page.
local function stack(page, part)
    local last = page.parts[#page.parts]
    if last then
        part:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -GAP)
    else
        part:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
    end
    page.parts[#page.parts + 1] = part
    return part
end

local function words(parent, text, token, font)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    fs:SetWidth(INNER)
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    NS.Skin.Font(fs)
    NS.Skin.Text(fs, token or "text.body")
    return fs
end

local function button(parent, label, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(BUTTON_W, BUTTON_H)
    b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.label:SetText(label)
    b:SetFontString(b.label)
    b:SetScript("OnClick", onClick)
    NS.SkinPaint(b, NS.Skin.Button)
    return b
end

local function choice(page, source, name, says)
    local b = CreateFrame("Button", nil, page)
    b:SetSize(INNER, CHOICE_H)
    b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    b.label:SetPoint("TOPLEFT", b, "TOPLEFT", GAP, -GAP)
    b.label:SetText(name)
    b.sample = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    b.sample:SetPoint("TOPLEFT", b.label, "BOTTOMLEFT", 0, -4)
    local small = words(b, says, "text.muted", "GameFontHighlightSmall")
    small:SetWidth(INNER - 2 * GAP)
    small:SetPoint("TOPLEFT", b.sample, "BOTTOMLEFT", 0, -4)
    NS.Skin.Tab(b, { text = b.label, selected = false })
    b:SetScript("OnClick", function() choose(source) end)
    frame.choices[source] = b
    return b
end

-- "+4 Intellect +2 Spirit": ours as the settings have them now, and EllesmereUI's as it draws them.
local function samples()
    local theirs = NS.StatPalette.Defaults()
    local plus = "|cff" .. NS.StatPalette.AMOUNT.plus
    local function line(front)
        local out = {}
        for i, stat in ipairs({ { "intellect", 4 }, { "spirit", 2 } }) do
            out[i] = ("%s+%d|r %s%s|r"):format(plus, stat[2], front(stat[1]), NS.Catalog.Get(stat[1]).label)
        end
        return table.concat(out, "  ")
    end
    frame.choices.ratingmaster.sample:SetText(line(function(key) return NS.StatColors.Code(key, true) end))
    frame.choices.ellesmere.sample:SetText(line(function(key)
        local c = theirs[key]
        return ("|cff%02x%02x%02x"):format(c[1] * 255 + 0.5, c[2] * 255 + 0.5, c[3] * 255 + 0.5)
    end))
end

local function newPage(f)
    local page = CreateFrame("Frame", nil, f)
    page:SetPoint("TOPLEFT", f.titleBar, "BOTTOMLEFT", PAD - 1, -PAD)
    page:SetSize(INNER, 1)
    page.parts = {}
    f.pages[#f.pages + 1] = page
    return page
end

local function buildQuestion(f)
    local page = newPage(f)
    stack(page, words(page, L["Who colors the stats?"], "heading", "GameFontNormal"))
    stack(page, words(page, L["EllesmereUI's Color Stats is on, and Rating Master can color the stats on an item's lines too. Choose one. What Rating Master adds to a line keeps Rating Master's softer colors."]))
    stack(page, choice(page, "ratingmaster", L["Rating Master"], L["You can change every color in the settings."]))
    stack(page, choice(page, "ellesmere", L["EllesmereUI"], L["The item's own lines stay as EllesmereUI colors them."]))
    stack(page, words(page, L["You can change this later on the Stat colors page of the settings."], "text.muted", "GameFontHighlightSmall"))
    f.continue = stack(page, button(page, L["Continue"], go))
end

local function buildSteps(f)
    local page = newPage(f)
    stack(page, words(page, L["Turn off EllesmereUI's coloring (optional)"], "heading", "GameFontNormal"))
    stack(page, words(page, L["Rating Master's colors replace EllesmereUI's, so it works with both on. Turning EllesmereUI's off is tidier:"]))
    stack(page, words(page, L["1. Type /eui."]))
    stack(page, words(page, L["2. Choose Forever Essentials, then the General tab."]))
    stack(page, words(page, L["3. Scroll to Simplified Stats and turn off Color Stats."]))
    f.live = stack(page, words(page, L["Color Stats is on."], "text.muted"))
    f.done = stack(page, button(page, L["Done"], close))
end

local function buildTitle(f)
    local bar = CreateFrame("Frame", nil, f)
    f.titleHeight = tonumber(NS.Skin.Token("title.height")) or 30
    bar:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
    bar:SetHeight(f.titleHeight)
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", function() f:StartMoving() end)
    bar:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
    f.titleBar, f.title = bar, bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.title:SetPoint("CENTER", bar, "CENTER", 0, 0)
    f.title:SetWordWrap(false)
    f.title:SetText(C.BRAND_SHORT .. " · " .. L["Stat colors"])
    NS.Skin.TitleBar(bar, { text = f.title })
    local marks = NS.Widgets.HeaderButtons(bar, { owner = addonName, frame = f, point = "RIGHT", y = 0, companion = true,
        makeClose = NS.MakeCloseButton, close = close })
    f.closeButton = marks and marks.close
    for _, mark in ipairs(marks and marks.right or {}) do
        mark.frame:SetFrameLevel(f:GetFrameLevel() + C.LAYERS.LEVEL.CHROME)
    end
end

local function build()
    local f = CreateFrame("Frame", NAME, UIParent, "BackdropTemplate")
    frame = f
    f:SetFrameStrata(C.LAYERS.STRATA.QUESTION)
    f:SetToplevel(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetWidth(WIDTH)
    f:Hide()
    f.pages, f.choices = {}, {}
    buildTitle(f)
    buildQuestion(f)
    buildSteps(f)
    choose("ratingmaster")
    NS.ApplySkin(f)
    NS.Skin.Shell(f, { noTopBar = true })
    NS.Skin.Header(f, { bars = { f.titleBar } })
    f:SetScript("OnShow", function()
        fit()
        startReading()
    end)
    f:SetScript("OnHide", onHide)
    if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, NAME) end
    NS.Fader(f)
end

function ColorWindow.Show(to)
    local timer = NS.DebugLog:OpenTimer("who colors the stats", frame and "transition" or "open")
    if not frame then build() end
    if to ~= 1 then unanswered() end                     -- the steps, asked for while it asks
    asking = to == 1
    samples()
    turnTo(to)
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    NS.FadeShow(frame)
    frame:Raise()
    timer:Done()
end

function ColorWindow.Hide(now)
    if not (frame and frame:IsShown()) then return end
    if not now then return close() end
    quiet = true
    NS.FadeHide(frame)
    local fader = NS.Fader(frame)
    if fader then fader:Finish() end
    quiet = false
    asking, step = false, nil
end

function ColorWindow.Step() return frame and frame:IsShown() and step or nil end

function ColorWindow.Frame() return frame end

if NS.Skin.OnLooksChanged then NS.Skin.OnLooksChanged(function() if frame then fit() end end) end
