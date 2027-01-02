-- tests/test_color_question.lua — who colors the stats, asked once when EllesmereUI does too: when it is asked
-- (modules/ColorQuestion.lua), and its window (modules/ColorWindow.lua). How it looks is for the smoke tests.
local T = _G.RTM_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local JOB, PICKER = "RatingMaster:statColors", "RatingMaster:skinPicker"

-- A game before its login, EllesmereUI beside us with Color Stats on: { ns, m, S, theirs, fighting }.
local function open(change)
    local g = { theirs = true, fighting = false }
    local ns, m = T.bootAddon{ mock = function(m)
        m.InCombatLockdown = function() return g.fighting end
        m.EllesmereUI = { _SimplifiedStats = { Get = function(key) return key == "colors" and g.theirs end } }
    end }
    g.ns, g.m = ns, m
    g.S, g.profile = g.m.LibStub("LibKa0s-Stepper-1.0"), g.ns.db.profile
    g.m.LibStub("LibKa0s-Widgets-1.0").FadeMode("instant")
    g.profile.skin.pickerSeen = true
    if change then change(g) end
    return g
end

local function login(g)
    g.ns.addon:OnEnable()
    g.S.RunIdle(PICKER)
    g.S.RunIdle(JOB)
    return g
end

-- The same player's next login: the session's own state is gone, the saved settings are not.
local function nextLogin(g)
    local saved = g.profile.colors
    return login(open(function(new)
        new.profile.colors.source, new.profile.colors.asked = saved.source, saved.asked
        new.theirs = g.theirs
    end))
end

local function fight(g, on)
    g.fighting = on
    g.m.__fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
end

local function window(g) return g.ns.ColorWindow.Frame() end
-- The step on screen, 0 for none.
local function step(g)
    local f = window(g)
    if not (f and f:IsShown()) then return 0 end
    return f.pages[2]:IsShown() and 2 or 1
end
-- The client hides it, as Escape does, and its script runs.
local function escape(g)
    window(g):Hide()
    window(g):__fire("OnHide")
end
local function press(button) button:__fire("OnClick") end
local function closeMark(g) press(window(g).closeButton) end
local function timers(g)
    local n = 0
    for _, t in ipairs(g.m.__timers()) do if t.delay == 0.5 then n = n + 1 end end
    return n
end

test("question_once: asked at the first login, with Rating Master picked, and not at the second", function()
    local g = login(open())
    assertEqual(step(g), 1)
    assertEqual(window(g).choice, "ratingmaster")
    assertFalse(g.profile.colors.asked, "not before there is an answer")
    press(window(g).continue)
    assertTrue(g.profile.colors.asked)
    assertEqual(g.profile.colors.source, "ratingmaster")
    -- red under: an answer that is not stored
    assertEqual(step(nextLogin(g)), 0)
end)

test("question_not_due: nobody is asked without a reason", function()
    local cases = {
        ["Color Stats is off"] = function(g) g.theirs = false end,
        ["our coloring is off"] = function(g) g.profile.colors.own = false end,
        ["EllesmereUI is not there"] = function(g) g.m.EllesmereUI = nil end,
        ["the addon is off"] = function(g) g.profile.enabled = false end,
    }
    for name, change in pairs(cases) do
        local g = login(open(change))
        assertEqual(step(g), 0, name)
        assertFalse(g.profile.colors.asked, name)
    end
end)

test("question_after_picker: it waits until the skin picker of a first start is closed", function()
    local g = login(open(function(g) g.profile.skin.pickerSeen = false end))
    -- red under: two windows at once
    assertEqual(step(g), 0)
    g.ns.SkinPickerSpec().onClose()
    g.m.__fireTimers()
    assertEqual(step(g), 1)
end)

test("question_picker_escape: the Escape that closes the skin picker does not close the question too", function()
    local g = login(open(function(g) g.profile.skin.pickerSeen = false end))
    local special = g.m.UISpecialFrames or {}
    g.m.UISpecialFrames = special
    -- The client goes through the list and hides what is shown; the picker, which is on it, asks as it closes.
    g.ns.SkinPickerSpec().onClose()
    for _, name in ipairs(special) do
        if name == "RatingMasterStatColorsWindow" and step(g) > 0 then escape(g) end
    end
    -- red under: a picker that opens the question while the client still goes through the list
    assertFalse(g.profile.colors.asked)
    g.m.__fireTimers()
    assertEqual(step(g), 1)
end)

test("question_later_on: Color Stats turned on later is asked about at the next login", function()
    local g = login(open(function(g) g.theirs = false end))
    g.theirs = true
    g.ns.SkinPickerSpec().onClose()
    g.m.__fireTimers()
    fight(g, true)
    fight(g, false)
    -- red under: a picker that asks whenever it closes
    assertEqual(step(g), 0)
    assertEqual(step(nextLogin(g)), 1)
end)

test("question_combat: never in a fight, and back after it", function()
    local g = login(open(function(g) g.fighting = true end))
    assertEqual(step(g), 0)
    fight(g, false)
    assertEqual(step(g), 1)
    fight(g, true)
    assertEqual(step(g), 0)
    assertFalse(g.profile.colors.asked, "a fight is no answer")
    fight(g, false)
    assertEqual(step(g), 1)
    press(window(g).continue)
    fight(g, true)
    assertEqual(step(g), 0)
    fight(g, false)
    assertEqual(step(g), 2, "the steps come back too")
    press(window(g).done)
    fight(g, true)
    fight(g, false)
    assertEqual(step(g), 0, "what was closed stays closed")
end)

test("question_escape: closing it is an answer, and keeps Rating Master", function()
    for name, close in pairs({ Escape = escape, ["the close mark"] = closeMark }) do
        local g = login(open())
        press(window(g).choices.ellesmere)
        close(g)
        assertEqual(step(g), 0, name)
        assertTrue(g.profile.colors.asked, name)
        -- red under: a choice taken before Continue
        assertEqual(g.profile.colors.source, "ratingmaster", name)
    end
end)

test("question_interface_hidden: hiding the whole interface is no answer", function()
    local g = login(open())
    window(g):__fire("OnHide")                            -- its parent went: its own shown flag stays
    assertFalse(g.profile.colors.asked)
    assertEqual(step(g), 1)
end)

test("question_ellesmere: choosing EllesmereUI ends there", function()
    local g = login(open())
    press(window(g).choices.ellesmere)
    press(window(g).continue)
    assertEqual(g.profile.colors.source, "ellesmere")
    assertTrue(g.profile.colors.asked)
    assertEqual(step(g), 0)
end)

test("question_steps: Rating Master goes on to the steps, and the line follows EllesmereUI's setting", function()
    local g = login(open())
    press(window(g).continue)
    assertEqual(step(g), 2)
    local on = window(g).live:GetText()
    g.theirs = false
    g.m.__fireTimers()
    -- red under: a line written once
    assertTrue(window(g).live:GetText() ~= on, on)
    g.theirs = true
    g.m.__fireTimers()
    assertEqual(window(g).live:GetText(), on)
    press(window(g).done)
    assertEqual(step(g), 0, "done with it still on")
    assertEqual(g.profile.colors.source, "ratingmaster")
    assertEqual(timers(g), 0, "nothing keeps reading")
end)

test("question_profile_switch: another profile takes it down, and neither was asked", function()
    local g = login(open())
    local first = g.profile.colors
    g.ns.db:SetProfile("Other")
    assertEqual(step(g), 0)
    assertFalse(first.asked)
    -- red under: closing it as an answer, which the new profile would get
    assertFalse(g.ns.db.profile.colors.asked)
end)

test("question_stand_down: turning the addon off takes it down and leaves nothing running", function()
    local g = login(open())
    press(window(g).continue)
    g.ns.SetByPath("enabled", false)
    assertEqual(step(g), 0)
    assertEqual(timers(g), 0)
    g = login(open())
    g.ns.SetByPath("enabled", false)
    assertEqual(step(g), 0)
    assertFalse(g.profile.colors.asked)
    g.ns.SetByPath("enabled", true)
    assertEqual(step(g), 0, "the next login asks")
end)

test("steps_from_settings: opened from the settings it changes none", function()
    local g = open(function(g) g.profile.colors.asked, g.profile.colors.source = true, "ellesmere" end)
    login(g)
    assertEqual(step(g), 0)
    g.ns.ColorWindow.Show(2)
    assertEqual(step(g), 2)
    press(window(g).done)
    g.ns.ColorWindow.Show(2)
    escape(g)
    assertEqual(step(g), 0)
    assertEqual(g.profile.colors.source, "ellesmere")
    assertTrue(g.profile.colors.asked)
end)

test("steps_over_question: the steps opened from the settings while it asks are its answer", function()
    local g = login(open())
    g.ns.ColorWindow.Show(2)
    press(window(g).done)
    -- red under: a question that is dropped and comes back after the next fight
    assertTrue(g.profile.colors.asked)
    fight(g, true)
    fight(g, false)
    assertEqual(step(g), 0)
end)

test("question_page_defaults: the page's Defaults does not ask again, a reset of the profile does", function()
    local g = open(function(g) g.profile.colors.asked = true end)
    login(g)
    g.ns.SetByPath("colors.own", false)
    g.ns.Helpers.RestoreDefaults("colors")
    assertTrue(g.profile.colors.own)
    -- red under: the hidden row on the Stat colors page
    assertTrue(g.profile.colors.asked)
    g.ns.db:ResetProfile()
    assertFalse(g.ns.db.profile.colors.asked)
end)
