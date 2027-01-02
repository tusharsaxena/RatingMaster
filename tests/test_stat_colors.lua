-- tests/test_stat_colors.lua — the stat palette (defaults/StatPalette.lua) and what modules/StatColors.lua makes of a
-- stat and a line with it, on the client's own strings.
local T = _G.RTM_TEST
local NS = T.NS
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

test("palette_whole: every result of the catalog has one place in the palette, and nothing else does", function()
    local count = {}
    for _, family in ipairs(NS.StatPalette.FAMILIES) do
        assertTrue(type(family.label) == "string" and family.label ~= "", "a family has a name")
        for _, one in ipairs(family) do count[one[1]] = (count[one[1]] or 0) + 1 end
    end
    -- red under: a stat added to the catalog and not to the palette, or listed twice
    for _, row in ipairs(NS.Catalog.ROWS) do
        assertEqual(count[row.key], 1, row.key)
        count[row.key] = nil
    end
    assertEqual(next(count), nil)
end)

test("palette_defaults: the profile starts with the spec's colors", function()
    local c = NS.defaults.profile.colors
    local function hex(v) return ("%02X%02X%02X"):format(v[1] * 255 + 0.5, v[2] * 255 + 0.5, v[3] * 255 + 0.5) end
    -- red under: bright and dim mixed up, or a color read wrong
    assertEqual(hex(c.bright.intellect), "69CCF0")
    assertEqual(hex(c.dim.mana), "569CBD")
    assertEqual(hex(c.bright.spellDamage), "C77DFF")
    assertEqual(c.bright.intellect[4], 1)
    assertEqual(c.source, "ratingmaster")
    assertEqual(c.amounts, "signed")
    assertEqual(c.own and c.gives and c.summary, true)
    assertEqual(c.asked, false)
end)

test("live_stamp: every settings write moves the stamp, and the group is read by reference", function()
    local before = NS.Live.stamp
    -- red under: a hover that cannot tell that a color inside the group changed
    NS.ReadLive()
    assertEqual(NS.Live.stamp, before + 1)
    assertEqual(NS.Live.colors, NS.db.profile.colors)
end)
