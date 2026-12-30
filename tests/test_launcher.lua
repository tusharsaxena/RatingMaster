-- tests/test_launcher.lua — one LDB object, registered on enable, its menu onto the verbs' handlers.
local T = _G.RTM_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

test("launcher: the object is the brand, the 128 px logo, registered once OnEnable runs", function()
    NS.db.profile.skin.pickerSeen = true
    NS.addon:OnEnable()
    assertTrue(NS.Launcher:IsRegistered(), "registered")
    local obj = NS.Launcher:Object()
    assertEqual(obj.label, "Ka0s Rating Master")
    assertEqual(obj.icon, NS.Constants.LOGO_ICON_PATH)
    assertEqual(obj.type, "launcher")
end)

test("launcher: the logo files are the ones the paths name (layout-§4)", function()
    for _, path in ipairs({ NS.Constants.LOGO_ICON_PATH, NS.Constants.LOGO_PATH }) do
        local rel = path:gsub("^Interface\\AddOns\\RatingMaster\\", ""):gsub("\\", "/")
        local f = io.open(rel, "rb")
        assertTrue(f ~= nil, "missing " .. rel)
        local head = f:read(18)
        f:close()
        assertEqual(head:byte(3), 2, rel .. " is an uncompressed true-color TGA")
        assertEqual(head:byte(17), 32, rel .. " is 32-bit")
    end
end)

test("launcher: left-click opens the settings panel through the same opener as /rtm config", function()
    local real, opened = NS.OpenOptionsPanel, 0
    NS.OpenOptionsPanel = function() opened = opened + 1 end
    NS.Launcher:Object().OnClick(nil, "LeftButton")
    NS.OpenOptionsPanel = real
    assertEqual(opened, 1)
end)

--- A headless MenuUtil whose rows keep their callbacks: CreateContextMenu runs the generator.
local function openMenu()
    local root = { rows = {} }
    local function row(kind, label, a, b)
        local e = { kind = kind, label = label, enabled = true }
        if kind == "checkbox" then e.isSelected, e.onSelect = a, b else e.onSelect = a end
        function e.SetEnabled(_, on) e.enabled = on and true or false end
        root.rows[#root.rows + 1] = e
        return e
    end
    function root.CreateTitle(_, label) return row("title", label) end
    function root.CreateCheckbox(_, label, isSelected, onSelect) return row("checkbox", label, isSelected, onSelect) end
    function root.CreateButton(_, label, onClick) return row("button", label, onClick) end
    local realMU = M.MenuUtil
    M.MenuUtil = { CreateContextMenu = function(owner, gen) gen(owner, root) end }
    NS.Launcher:Object().OnClick(nil, "RightButton")
    M.MenuUtil = realMU
    return root.rows
end

local function entry(rows, label)
    for _, r in ipairs(rows) do if r.label == label then return r end end
end

test("launcher: the menu is Enabled and Test mode (launcher-§2)", function()
    NS.db.profile.skin.pickerSeen = true
    NS.addon:OnEnable()
    local out = {}
    for _, r in ipairs(openMenu()) do if r.kind == "checkbox" then out[#out + 1] = r.label end end
    -- red under: an entry for a lock, a window or a simulator this addon does not have
    assertEqual(table.concat(out, "|"), "Enabled|Test mode")
end)

test("launcher: each entry runs the verb's own handler and reads its state", function()
    NS.db.profile.skin.pickerSeen = true
    NS.addon:OnEnable()
    entry(openMenu(), "Test mode").onSelect()
    assertTrue(NS.IsTestMode(), "Test mode turns test mode on")
    assertTrue(entry(openMenu(), "Test mode").isSelected(), "and shows it ticked")
    entry(openMenu(), "Test mode").onSelect()
    assertTrue(not NS.IsTestMode(), "and off")
    entry(openMenu(), "Enabled").onSelect()
    assertTrue(NS.IsStoodDown(), "Enabled turns the addon off")
    entry(openMenu(), "Enabled").onSelect()
    assertTrue(not NS.IsStoodDown(), "and on again")
end)
