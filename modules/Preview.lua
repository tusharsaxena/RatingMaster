local addonName, NS = ...
-- modules/Preview.lua — the live preview: a small window beside the settings with a tooltip in it, filled with made-up
-- items (modules/SampleItems.lua) the way a real one is (spec §7). It is what test mode shows.
--
--   Preview.Show(key, full)     one sample, plain or in full detail
--   Preview.Frame()             the window once it was built, for the suites
--
-- NEVER ALONE. It hangs on the settings window as its child, so it moves, hides and closes with it, and closing the
-- settings ends test mode. Turning test mode on opens the settings when none of our pages is showing. Hiding the
-- interface (Alt-Z) hides both and ends nothing. Combat ends test mode (core/RatingMaster.lua), and with it this.
--
-- THE SAME PATH. The answer comes from NS.Answer.Make, the lines and the block from ItemTip.Build, TipLines.Write and
-- TipBlock.Draw. The tooltip is one of our own, made of the client's template and filled line by line: no item of
-- the game's is ever set on it. General visibility does not count here, since the preview is asked for.
--
-- WHAT IT FOLLOWS. Every settings write and profile change (NS.MSG.SETTINGS_CHANGED), a skin switch, your
-- specialization, talents and level, and your numbers, which the game says after those. What comes together (a page's
-- Defaults, a change of gear) draws it once, a frame later.
--
-- A COMPANION WINDOW (standalone-windows): a close mark alone, no place of its own to remember. It can be dragged aside by its
-- title bar while it is up; the next time it is docked again.

NS.Preview = {}
local Preview = NS.Preview
local C, Compat = NS.Constants, NS.Compat
local L = NS.L

local WIDTH, PAD, GAP = 320, 10, 8                       -- the tooltip's least width, the margin, the room to the settings
local BUTTON_H, BUTTON_GAP, PER_ROW = 22, 4, 3
local MODIFIER = { shift = L["With Shift"], ctrl = L["With Ctrl"], alt = L["With Alt"] }

local frame
local current, full = "chest", false
local waiting = false

local function profile() return NS.db.profile end
local function settingsShown() return type(SettingsPanel) == "table" and SettingsPanel:IsShown() == true end
local function endTestMode() if NS.IsTestMode() then NS.ToggleTestMode() end end

-- ── Where it stands ───────────────────────────────────────────────────────────────────────────

-- At the right of the settings, else at the left. Where neither has the room it is kept on the screen, and covers the
-- list of categories at the left before any setting.
local function dock()
    if frame.moved then return end
    local left, right = Compat.RoomBeside(SettingsPanel)
    local crowded = left ~= nil and right ~= nil and right < frame.width + GAP
    frame:ClearAllPoints()
    if crowded then
        frame:SetPoint("TOPRIGHT", SettingsPanel, "TOPLEFT", -GAP, 0)
    else
        frame:SetPoint("TOPLEFT", SettingsPanel, "TOPRIGHT", GAP, 0)
    end
end

local function fit()
    local f = frame
    if not f.above then return end                       -- nothing was drawn yet
    local width, height = Compat.FrameSize(f.tip)
    local _, note = Compat.FrameSize(f.note)
    f.width = math.max(WIDTH, width or 0) + 2 * PAD
    local below = f.note:IsShown() and (note or 0) + PAD or 0
    f:SetSize(f.width, f.above + (height or WIDTH) + below + PAD)
    dock()
end

-- What is over the tooltip: the title bar, the test strip and the buttons.
local function layout()
    local f = frame
    local y = f.titleHeight + 1 + (f.strip and f.strip:BodyOffset() or 0) + PAD
    f.buttons:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -y)
    y = y + f.buttonRows * (BUTTON_H + BUTTON_GAP)
    local always = profile().summary.detail == "always"
    for _, button in pairs(f.views) do button:SetShown(not always) end
    f.above = y + (always and 0 or BUTTON_H + BUTTON_GAP) + PAD - BUTTON_GAP
end

-- ── What it shows ─────────────────────────────────────────────────────────────────────────────

local function fill(tip, answer, block, lines)
    local item, color = answer.item, NS.SkinColor
    tip:SetOwner(frame, "ANCHOR_NONE")
    tip:ClearAllPoints()
    tip:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -frame.above)
    -- An owned tooltip goes to the tooltips' own layer, over every window: this one is part of ours.
    tip:SetFrameStrata(C.LAYERS.STRATA.PREVIEW)
    tip:SetFrameLevel(frame:GetFrameLevel() + C.LAYERS.LEVEL.CONTENT)
    tip:SetMinimumWidth(WIDTH)
    tip:AddLine(item.name, color("gtip.title"))
    for _, line in ipairs(item.shown) do
        local r, g, b = color(line.token)
        tip:AddLine(line.text, r, g, b, line.wrap)
    end
    if lines then NS.TipLines.Write(tip, lines) end
    if block then NS.TipBlock.Draw(tip, block) end
    tip:Show()
end

-- Painting a button is most of what a drawing costs, and a dragged slider draws at every step.
local function pick(buttons, key)
    for name, button in pairs(buttons) do
        local on = name == key
        if button.picked ~= on then
            button.picked = on
            NS.Skin.SetTabSelection(button, on)
        end
    end
end

-- What has to be said about what is shown, or nil.
local function noteOf(cfg, answer, example)
    if not cfg.enabled then return nil end
    if answer.comparison.mode == "worn" and not cfg.worn then
        return L["Turn on Show on items you wear, on the Comparison page, for its totals."]
    end
    return example and cfg.badge and L["The upgrade figure here uses example weights, not Pawn's or yours."] or nil
end

local function draw()
    if not (frame and NS.IsTestMode()) then return end
    local cfg = profile()
    local detail = cfg.summary.detail
    local answer, example = NS.SampleItems.Answer(current, cfg)
    frame.views.full.label:SetText(MODIFIER[detail] or "")
    local note = noteOf(cfg.summary, answer, example)
    frame.note:SetText(note or "")
    frame.note:SetShown(note ~= nil)
    pick(frame.samples, current)
    pick(frame.views, full and "full" or "plain")
    layout()
    fill(frame.tip, answer, NS.ItemTip.Build(answer, cfg, full or detail == "always"))
    fit()
end

--- Show one sample, plain or in full detail.
function Preview.Show(key, detail)
    current, full = key, detail == true
    draw()
end

-- ── The window ────────────────────────────────────────────────────────────────────────────────

local function button(parent, words, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize((WIDTH - (PER_ROW - 1) * BUTTON_GAP) / PER_ROW, BUTTON_H)
    b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.label:SetWordWrap(false)
    b.label:SetText(words)
    NS.Skin.Tab(b, { text = b.label, selected = false })
    b:SetScript("OnClick", onClick)
    return b
end

local function buildButtons(f)
    f.buttons = CreateFrame("Frame", nil, f)
    f.buttons:SetSize(WIDTH, 1)
    f.samples, f.views = {}, {}
    local function place(b, n)
        local column, row = (n - 1) % PER_ROW, math.floor((n - 1) / PER_ROW)
        b:SetPoint("TOPLEFT", f.buttons, "TOPLEFT", column * (WIDTH + BUTTON_GAP) / PER_ROW, -row * (BUTTON_H + BUTTON_GAP))
        return b
    end
    local list = NS.SampleItems.List()
    for i, sample in ipairs(list) do
        f.samples[sample.key] = place(button(f.buttons, sample.label, function() Preview.Show(sample.key, full) end), i)
    end
    f.buttonRows = math.ceil(#list / PER_ROW)
    local first = f.buttonRows * PER_ROW + 1
    f.views.plain = place(button(f.buttons, L["Normal"], function() Preview.Show(current, false) end), first)
    f.views.full = place(button(f.buttons, "", function() Preview.Show(current, true) end), first + 1)
end

local function buildTitle(f)
    local bar = CreateFrame("Frame", nil, f)
    f.titleHeight = tonumber(NS.Skin.Token("title.height")) or 30
    bar:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
    bar:SetHeight(f.titleHeight)
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", function()
        f.moved = true
        f:StartMoving()
    end)
    bar:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
    f.titleBar, f.title = bar, bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.title:SetPoint("CENTER", bar, "CENTER", 0, 0)
    f.title:SetWordWrap(false)
    f.title:SetText(C.BRAND_SHORT .. " · " .. L["Live preview"])
    NS.Skin.TitleBar(bar, { text = f.title })
    local marks = NS.Widgets.HeaderButtons(bar, { owner = addonName, frame = f, point = "RIGHT", y = 0, companion = true,
        makeClose = NS.MakeCloseButton, close = endTestMode })
    f.headerButtons, f.closeButton = marks, marks.close
    for _, mark in ipairs(marks.right) do mark.frame:SetFrameLevel(f:GetFrameLevel() + C.LAYERS.LEVEL.CHROME) end
    f.strip = NS.Widgets.TestStrip(f, { kind = "test", text = L["Test mode: made-up items, not yours"], owner = addonName,
        icon = NS.Icon("info"), onEnd = endTestMode, dock = "title", titleBar = bar, window = f })
    f.strip:Show()
end

local function build()
    local f = CreateFrame("Frame", nil, SettingsPanel, "BackdropTemplate")
    frame = f
    f:SetFrameStrata(C.LAYERS.STRATA.PREVIEW)
    f:SetFrameLevel(SettingsPanel:GetFrameLevel() + C.LAYERS.LEVEL.DOCKED)
    f:SetToplevel(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:Hide()
    buildTitle(f)
    buildButtons(f)
    -- The lines are found by the tooltip's name, so it has to have one.
    f.tip = CreateFrame("GameTooltip", addonName .. "PreviewTooltip", f, "GameTooltipTemplate")
    f.tip:HookScript("OnSizeChanged", fit)
    f.note = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.note:SetPoint("TOPLEFT", f.tip, "BOTTOMLEFT", 0, -PAD)
    f.note:SetWidth(WIDTH)
    f.note:SetJustifyH("LEFT")
    NS.Skin.Font(f.note)
    NS.Skin.Text(f.note, "text.muted")
    NS.ApplySkin(f)
    NS.Skin.Shell(f, { noTopBar = true })
    NS.Skin.Header(f, { bars = { f.titleBar } })
    -- A tooltip loses what is on it when it goes off the screen, and measures nothing there: it is filled again as the
    -- settings open under it, or the interface comes back.
    f:SetScript("OnShow", draw)
    f:SetScript("OnHide", function()
        if not settingsShown() then endTestMode() end
    end)
    NS.Fader(f)
end

-- ── On and off ────────────────────────────────────────────────────────────────────────────────

local function open()
    local timer = NS.DebugLog:OpenTimer("live preview", frame and "transition" or "open")
    if not NS.SettingsPageShown() then
        local opened = NS.OpenOptionsPanel("summary")
        if not opened then
            -- `false` is a refusal that was said already.
            if opened == nil then NS.Print(L["Test mode shows its preview beside the settings, and they could not be opened."]) end
            return endTestMode()
        end
    end
    timer:Mark("settings")
    if not frame then build() end
    frame.moved = false
    NS.FadeShow(frame)
    draw()
    timer:Done()
end

local function close()
    if not frame then return end
    NS.FadeHide(frame)
    -- With the settings gone nobody would see it fade, and it would still be fading if they came back.
    local fader = not settingsShown() and NS.Fader(frame)
    if fader then fader:Finish() end
end

local function later()
    waiting = false
    draw()
end

local function soon()
    if not (frame and NS.IsTestMode()) or waiting then return end
    waiting = true
    NS.addon:ScheduleTimer(later, 0)
end

local function changed()
    if NS.SchemaRuntime.InBulk() then soon() else draw() end
end

function Preview.Frame() return frame end

function NS.addon:OnPreviewCharacter(event, unit)
    if event == "PLAYER_SPECIALIZATION_CHANGED" and not NS.Context.MayBeYou(unit) then return end
    draw()
end
function NS.addon:OnPreviewValues(_, unit) if NS.Context.MayBeYou(unit) then soon() end end

-- After modules/Context.lua's own rows for them, so your character is read again first.
for _, event in ipairs({ "PLAYER_LEVEL_CHANGED", "PLAYER_TALENT_UPDATE", "PLAYER_SPECIALIZATION_CHANGED", "TRAIT_CONFIG_UPDATED",
                         "ACTIVE_COMBAT_CONFIG_CHANGED" }) do
    NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { event, "OnPreviewCharacter" }
end
for _, event in ipairs({ "UNIT_STATS", "COMBAT_RATING_UPDATE", "MASTERY_UPDATE" }) do
    NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { event, "OnPreviewValues" }
end

local target = NS.NewBusTarget()
target:RegisterMessage(NS.MSG.TEST_MODE_CHANGED, function(_, on) if on then open() else close() end end)
target:RegisterMessage(NS.MSG.SETTINGS_CHANGED, changed)

-- A timer that was waiting is canceled with the rest.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() waiting = false end

if NS.Skin.OnLooksChanged then NS.Skin.OnLooksChanged(draw) end
