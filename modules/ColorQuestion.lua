local _, NS = ...
-- modules/ColorQuestion.lua — when to ask who colors the stats an item prints: Rating Master, or EllesmereUI, which does it
-- too while its Color Stats is on. Once in a profile, at a login. The window is modules/ColorWindow.lua's.
--
--   ColorQuestion.Login()           ask in the idle moment after this login, if there is a reason to
--   ColorQuestion.PickerClosed()    the skin picker of a first start was closed: what waited for it may come
--   ColorQuestion.Answer(source)    store that it was asked, and the choice; nil leaves the one there is
--   ColorQuestion.Drop()            take it down unanswered: the next login asks again
--
-- NOT AN ANSWER: a fight, which hides the window and gives it back afterwards, turning the addon off, and a change of
-- profile.

NS.ColorQuestion = {}
local ColorQuestion = NS.ColorQuestion

local JOB, WAIT = "RatingMaster:statColors", 2           -- seconds after the login, without the library's idle moment

local due = false                                        -- this login found a reason to ask, and it was not answered
local resume                                             -- the step a fight took off the screen

local function reason()
    return not NS.IsStoodDown() and NS.GetSetting("colors.own") == true and NS.GetSetting("colors.asked") ~= true
        and NS.Compat.EllesmereColors()
end

local function ask()
    if not (due and reason()) then return end
    if NS.GetSetting("skin.pickerSeen") ~= true or NS.Compat.InCombatLockdown() then return end
    NS.ColorWindow.Show(1)
end

function ColorQuestion.Login()
    if NS.GetSetting("colors.asked") == true then return end
    local function job()
        due = reason()
        ask()
    end
    local Stepper = LibStub and LibStub("LibKa0s-Stepper-1.0", true)
    if Stepper then Stepper.WhenIdle(JOB, job) else NS.addon:ScheduleTimer(job, WAIT) end
end

-- A frame later: Escape closes the picker while the client goes through its list of windows to close, and a window that
-- opens then is closed with them, unseen and answered.
function ColorQuestion.PickerClosed()
    if due then NS.addon:ScheduleTimer(ask, 0) end
end

function ColorQuestion.Answer(source)
    due = false
    if source then NS.SetByPath("colors.source", source) end
    NS.SetByPath("colors.asked", true)
end

function ColorQuestion.Drop()
    due, resume = false, nil
    NS.ColorWindow.Hide(true)
end

function NS.addon.OnQuestionCombat()
    resume = NS.ColorWindow.Step()
    NS.ColorWindow.Hide(true)
end

function NS.addon.OnQuestionAfterCombat()
    local step = resume
    resume = nil
    if step == 2 then NS.ColorWindow.Show(2) else ask() end
end

NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_DISABLED", "OnQuestionCombat" }
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_ENABLED", "OnQuestionAfterCombat" }
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = ColorQuestion.Drop
