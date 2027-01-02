local addonName, NS = ...
-- core/Constants.lua — the brand, the logo paths and the monospace face.
NS.Constants = NS.Constants or {}
local C = NS.Constants

-- The brand in plain text (launcher-§1): the LDB label, the skin picker's owner label, the Options
-- parent title and the diagnostics markers, the surfaces that list this addon among others. Never the
-- TOC ## Title, never the folder name.
C.BRAND = "Ka0s Rating Master"
-- The bare addon name, the brand inside this addon's own windows (standalone-windows, *Title text*):
-- the debug console's title and the perf window's.
C.BRAND_SHORT = "Rating Master"

-- A real client font as the last rung, never nil (debug-logging-§2).
C.FALLBACK_FONT = "Fonts\\FRIZQT__.TTF"
C.FONT_MONO_NAME = "JetBrains Mono"
C.FONT_MONO = NS.MediaFont and NS.MediaFont(C.FONT_MONO_NAME) or C.FALLBACK_FONT

-- The landing page's logo (300x300) and the icon-sized one (128x128, uncompressed 32-bit) that is
-- also the TOC's ## IconTexture, the minimap button and the broker icon (layout-§4, launcher-§4).
C.LOGO_PATH = ("Interface\\AddOns\\%s\\media\\logos\\%s.logo.tga"):format(addonName, addonName:lower())
C.LOGO_ICON_PATH = ("Interface\\AddOns\\%s\\media\\logos\\%s.logo.128.tga")
    :format(addonName, addonName:lower())

-- The minimap button's visibility as the CLI path reads it (launcher-§3). The stored key stays
-- LibDBIcon's own `global.minimap.hide`; the row's get/set invert onto it.
C.MINIMAP_PATH = "global.minimap.shown"

-- The layers (frame-layering-§5). Two frames are this addon's own. One is the live preview beside the settings
-- (modules/Preview.lua). It is the settings window's child and stands in that window's strata, HIGH, DOCKED levels
-- over it: where the screen has no room beside the settings the two overlap. In it the tooltip is
-- + CONTENT and the title bar's marks + CHROME; the test strip under the title bar takes the level the library gives.
-- The other asks who colors the stats (modules/ColorWindow.lua), in DIALOG, over the settings it is also opened from.
-- Not ours, and relied on: the debug console and the perf panel DIALOG, the skin picker and menus FULLSCREEN_DIALOG,
-- the game's tooltips TOOLTIP.
C.LAYERS = {
    STRATA = { PREVIEW = "HIGH", QUESTION = "DIALOG" },
    LEVEL  = { CONTENT = 2, CHROME = 10, DOCKED = 100 },
}
