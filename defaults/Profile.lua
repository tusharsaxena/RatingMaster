local _, NS = ...
-- defaults/Profile.lua — the AceDB defaults tree, the only place a default is written
-- (savedvariables-§2). Every schema row's `default` reads it.

local BRIGHT, DIM = NS.StatPalette.Defaults()

NS.defaults = {
    profile = {
        enabled    = true,       -- the Enable Ka0s Rating Master row (slash `enable` / `disable`)
        visibility = "always",   -- when tooltips get this addon's text (always, inCombat, outOfCombat, never)
        -- The General > Window tab (options-ui-§24): windows fade in on show and out on hide, the
        -- durations in seconds (0 = no fade). LibKa0s-Widgets-1.0's fader reads this table at every
        -- show and hide (W.RegisterFade, core/WidgetsSetup.lua); the library's own windows follow it.
        -- `toolScale` (LibKa0s#167) is the size of those library windows, read from the same table.
        general = { fade = true, fadeIn = 0.2, fadeOut = 0.2, toolScale = 1 },
        -- The skin (core/SkinSetup.lua). `pickerSeen` marks the first-run picker closed on this profile.
        skin = {
            source = "ka0s", skin = NS.DEFAULT_SKIN, ignorePanel = true, ignoreFonts = false,
            font = "", texture = "", outline = "hud", pickerSeen = false,
        },
        -- The upgrade figure (modules/Score.lua): where it comes from (auto, pawn, weights, off), and your own
        -- weights, { [Context.Get().build] = { [Score.Keys() key] = n } }. Written whole, never in place. `useEffects`:
        -- whether a "Use:" effect counts, spread over its cooldown.
        upgrade = { source = "auto", useEffects = true, weights = {} },
        -- The text after a stat on an item's own lines (modules/TipLines.lua). The decimals and the ~ are the block's settings
        -- below; the key for full detail is too.
        lines = { enabled = true },
        -- The colors of the stats' names (modules/StatColors.lua): on the item's own lines, in what they give, and in the block.
        colors = {
            own = true, gives = true, summary = true,
            source = "ratingmaster",   -- who colors the item's own stats while EllesmereUI does too: ratingmaster, ellesmere
            amounts = "signed",        -- an amount on an item's line: signed (green, red, white), game (as it is)
            asked = false,             -- whether this profile was asked about `source` (modules/ColorQuestion.lua)
            bright = BRIGHT, dim = DIM,   -- [catalog key] = { r, g, b, a } (defaults/StatPalette.lua)
        },
        -- The block under an item's text (modules/TipView.lua).
        summary = {
            enabled = true,
            layout = "table",        -- table, bars, gain
            show = "both",           -- the table's figures: both, change, total
            detail = "shift",        -- what brings full detail: shift, ctrl, alt, always
            decimals = 2,            -- of a percentage
            heading = true,          -- the addon's name over the block
            badge = true,            -- the upgrade figure
            hideUnchanged = false,
            estimates = true,        -- mark a figure from a published formula with ~
            uncounted = true,        -- say what was not counted, in full detail
            worn = false,            -- the totals of an item you are wearing
        },
        -- The game's own changes under the items you wear (modules/TipCompare.lua): whether they are taken off. The block
        -- stands in for them, so they stay while it is switched off.
        compare = { hideGame = true },
        -- Your own lists of results, { [Context.Get().build] = { { key, when }, ... } }; a build without one has the
        -- default (defaults/StatLists.lua). Written whole, never in place.
        stats = { lists = {} },
    },
    global = {
        schemaVersion = 0,             -- raised by the migration runner (core/Database.lua)
        minimap = { hide = false },    -- LibDBIcon's own table (launcher-§3)
    },
}
