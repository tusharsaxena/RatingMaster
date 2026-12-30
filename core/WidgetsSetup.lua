local addonName, NS = ...
-- core/WidgetsSetup.lua — this addon's fade config, handed to LibKa0s-Widgets-1.0's fader
-- (standalone-windows, *Fading in and out*).

local W = LibStub and LibStub("LibKa0s-Widgets-1.0", true)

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
