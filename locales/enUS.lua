local _, NS = ...
-- locales/enUS.lua — NS.L and its metatable fallback: the key IS the English string (localization).
--
-- LOAD-BEARING: creates NS.L, which core/Namespace.lua and every settings file read at load.

NS.L = setmetatable({}, { __index = function(_, k) return k end })
local L = NS.L

-- Every key below is the English string itself (localization-§1), in key order.
L["%s is unavailable: the LibKa0s library did not load."] = true
L["%s, so performance measurement is unavailable."] = true
L["%s, so the debug console window is unavailable."] = true
L["%s, so the settings panel is unavailable."] = true
L["%s, so there is no minimap button and no broker plugin."] = true
L["%s: %d lines written to the debug console. Use Copy to share it."] = true
L["%s: %s"] = true
L["%s; running on reduced built-in fallbacks."] = true
L["All settings reset to defaults."] = true
L["All text"] = true
L["Choose a skin: open the skin picker"] = true
L["Combat check ready. Hit any enemy and keep fighting for five seconds."] = true
L["Combat check saved. After the fight, type /reload to write it to disk."] = true
L["Comparison"] = true
L["Debug console"] = true
L["Diagnostic report written to the debug console: %d lines. Use Copy to share it."] = true
L["Font outline"] = true
L["Font"] = true
L["General"] = true
L["HUD text only"] = true
L["Here the display is the text this addon adds to item tooltips."] = true
L["Ignore fonts"] = true
L["Ignore settings panel"] = true
L["Item lines"] = true
L["Ka0s Default"] = true
L["Ka0s skins"] = true
L["Keep every font in this addon as the game draws it. The skin still colors the text."] = true
L["Keep this addon's settings panel in the game's own look. Its other surfaces still wear the skin."] = true
L["List available commands"] = true
L["List every setting and its current value"] = true
L["Measure performance \226\128\148 try `/rtm perf` for the workflow"] = true
L["No spare gear was found in your bags, so one part is missing. Put a wearable item in a bag and run it again."] = true
L["Not available during a performance capture."] = true
L["Off"] = true
L["Open the settings panel"] = true
L["Print a setting's current value \226\128\148 `/rtm get <path>`"] = true
L["Print the addon version"] = true
L["Probe saved. Type /reload to write it to disk."] = true
L["Profiles"] = true
L["Record what this client answers \226\128\148 also `/rtm probe combat` and `/rtm probe shift`"] = true
L["Recorded %d of %d. Now do the same on an item you are wearing."] = true
L["Reload your interface (/reload) to finish changing the skin."] = true
L["Reset one setting to its default \226\128\148 `/rtm reset <path>`"] = true
L["Reset this profile to defaults"] = true
L["Reset this profile to the addon's defaults? Everything you have configured in it is discarded \226\128\148 your other profiles are not affected."] = true
L["Set a setting \226\128\148 `/rtm set <path> <value>` (try /rtm list)"] = true
L["Shift check ready. Rest the mouse on an item in your bags for two seconds, then hold Shift for two seconds."] = true
L["Shift check saved. Type /reload to write it to disk."] = true
L["Skin picker seen"] = true
L["Skin source"] = true
L["Skin"] = true
L["Slash Commands"] = true
L["Stats"] = true
L["Summary"] = true
L["Test mode cannot start in combat."] = true
L["Test mode is off."] = true
L["Test mode is on. This version has no preview to show yet."] = true
L["Text after a stat on the item's own lines."] = true
L["Texture"] = true
L["That fight ended too soon. Fight again for at least five seconds."] = true
L["The Ka0s skin this addon wears. Changes its text in item tooltips, its tool windows and the settings pages right away."] = true
L["The LibKa0s library is missing from this installation of Ka0s Rating Master (expected in libs/LibKa0s)"] = true
L["The block at the bottom of an item tooltip."] = true
L["The figure that says how much better or worse an item is."] = true
L["The font this addon's text uses, over the skin's own. Empty keeps the skin's."] = true
L["The probe cannot start in combat. Leave combat and try again."] = true
L["The texture this addon's bars use, over the skin's own. Empty keeps the skin's."] = true
L["There is nothing to set here in this version yet."] = true
L["This client gives no item tooltip callback. That answer is saved. Type /reload to write it to disk."] = true
L["Toggle the debug console \226\128\148 `on`/`off` enable/disable logging"] = true
L["Turn test mode on or off"] = true
L["Turn the addon off \226\128\148 `/rtm enable` turns it back on"] = true
L["Turn the addon on"] = true
L["Upgrade figure"] = true
L["Usage: /rtm probe, /rtm probe combat or /rtm probe shift"] = true
L["What an item is compared against."] = true
L["Where the skin outlines this addon's text: all of it, its HUD text only, or nowhere."] = true
L["Where this addon's look comes from: the Ka0s skin chosen below, or EllesmereUI."] = true
L["Whether the first-run skin picker was closed on this profile."] = true
L["Which stats appear, in which order, and when."] = true
L["Write the diagnostics report to the debug console"] = true
L["You are not wearing that item. Rest the mouse on one you are wearing and hold Shift again."] = true
L["You are wearing that item. Rest the mouse on an item in your bags and hold Shift again."] = true
L["debug logging OFF"] = true
L["debug logging ON"] = true
L["no holds"] = true
L["unknown command '%s'"] = true
L["v%s slash commands"] = true

-- The metatable answers the key itself; `true` above only documents the key. Replace each `true`
-- with the key so a lookup never answers a boolean.
for k, v in pairs(L) do if v == true then rawset(L, k, k) end end
