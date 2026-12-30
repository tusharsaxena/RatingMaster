local addonName, NS = ...
-- core/WidgetsSetup.lua — LibKa0s-Widgets-1.0: the fade config its fader reads (standalone-windows, *Fading in and
-- out*), the fade of our own window, its strip and marks (NS.Widgets), and the drag list the Stats page is made of.

local W = LibStub and LibStub("LibKa0s-Widgets-1.0", true)

-- The live preview's test strip and close mark (modules/Preview.lua). That window opens beside the settings, which need
-- the same library, so without it nobody asks.
NS.Widgets = W or { TestStrip = function() return nil end, HeaderButtons = function() return nil end }

local fades = W ~= nil and type(W.FadeShow) == "function"

--- Fade `frame` as the General > Window tab says, from its first show on.
function NS.Fader(frame) return fades and W.Fader(frame, { owner = addonName }) or nil end

--- Show `frame` with a fade; one that was fading out comes back.
function NS.FadeShow(frame)
    if fades then return W.FadeShow(frame, addonName) end
    frame:Show()
    return true
end

--- Hide `frame` after a fade.
function NS.FadeHide(frame)
    if fades then return W.FadeHide(frame, addonName) end
    frame:Hide()
    return true
end

--- Register this addon's fade config with the library (OnInitialize): the library's own windows (the
--- debug console, the copy window, the perf panel, the skin picker) follow the General > Window tab,
--- read at every show and hide, so a write or a profile switch needs nothing else.
function NS.RegisterFadeConfig()
    if not (W and type(W.RegisterFade) == "function") then return end
    W.RegisterFade(addonName, function()
        local p = NS.db and NS.db.profile
        return p and p.general or nil
    end)
end

--- LibKa0s-Widgets-1.0's drag list over `parent`, this addon named as its owner; nil without the library.
--- @param parent table
--- @param opts table  W.ReorderPool's
--- @return table|nil
function NS.MakeReorderPool(parent, opts)
    if not (W and type(W.ReorderPool) == "function") then return nil end
    local own = {}
    for k, v in pairs(opts) do own[k] = v end
    own.owner = addonName
    return W.ReorderPool(parent, own)
end

--- The room a drag list's handle takes at the left of a row.
function NS.ReorderGutter() return W and W.ROW_BOX and W.ROW_BOX.HANDLE_W or 0 end
