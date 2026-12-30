-- tests/test_skinsetup.lua — the skin owner (skinning): registration, the stored choice, the verb.
local T = _G.RTM_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

test("skin: this addon is a registered owner wearing its stored choice", function()
    local lib = M.LibStub("LibKa0s-Skin-1.0")
    assertTrue(lib:IsOwner("RatingMaster"), "RegisterOwner ran at load")
    local source, skin = lib:GetChoice("RatingMaster")
    local s2, k2 = NS.SkinChoice()
    assertEqual(source .. ":" .. skin, s2 .. ":" .. k2)
end)

test("skin: writing the skin row applies it through the owner", function()
    NS.SetByPath("skin.skin", "ka0s")
    local _, skin = M.LibStub("LibKa0s-Skin-1.0"):GetChoice("RatingMaster")
    assertEqual(skin, "ka0s")
    NS.SetByPath("skin.skin", NS.DEFAULT_SKIN)
end)

test("skin: the picker's preview is the test mode (skinning-§10)", function()
    local spec = NS.SkinPickerSpec()
    assertEqual(spec.preview.mode, "test")
    spec.preview.enter()
    assertTrue(NS.IsTestMode(), "enter turns test mode on")
    spec.preview.exit()
    assertTrue(not NS.IsTestMode(), "exit turns it off")
end)

test("skin: /rtm skin opens the library's picker", function()
    local real, seen = NS.Helpers.SkinVerb, nil
    NS.Helpers.SkinVerb = function(spec) seen = spec return {}, nil end
    NS.Slash:OnSlash("skin")
    NS.Helpers.SkinVerb = real
    assertTrue(seen ~= nil and seen.owner == "RatingMaster", "the verb handed the library this owner's spec")
end)

-- skinning-§3 (owner ruling of 2026-10-30): the Scope's *Ignore settings panel* defaults to on in
-- every profile, so the settings panel keeps the client's look until the player clears it.
test("skin: Ignore settings panel defaults to on, Ignore fonts to off (skinning-§3)", function()
    assertEqual(NS.defaults.profile.skin.ignorePanel, true, "defaults: ignorePanel")
    assertEqual(NS.defaults.profile.skin.ignoreFonts, false, "defaults: ignoreFonts")
end)

test("skin picker: the first login's waits for the idle moment, and one closed or opened since is left alone", function()
    local function login()
        local ns, _, m = T.bootAddon()
        local up, hid = 0, 0
        local pick, hide = ns.Helpers.SkinPicker, ns.Helpers.HideSkinPicker
        ns.Helpers.SkinPicker = function(...) up = up + 1 return pick(...) end
        ns.Helpers.HideSkinPicker = function(...) hid = hid + 1 return hide(...) end
        ns.addon:OnEnable()
        return ns, m.LibStub("LibKa0s-Stepper-1.0"), function() return up end, function() return hid end
    end
    local _, S, up = login()
    -- red under: OnEnable building the picker in the login's own frame (performance-§13)
    T.assertEqual(up(), 0)
    T.assertEqual(S.IdleState("RatingMaster:skinPicker"), "queued")
    S.RunIdle("RatingMaster:skinPicker")
    T.assertEqual(up(), 1)

    local ns
    ns, S, up = login()
    ns.SetByPath("enabled", false)
    S.RunIdle("RatingMaster:skinPicker")
    T.assertEqual(up(), 0, "off since")

    local hid
    ns, S, up, hid = login()
    ns.db.profile.skin.pickerSeen = true
    S.RunIdle("RatingMaster:skinPicker")
    -- red under: a job that calls MaybeShowSkinPicker without asking, which shuts one `/rtm skin` opened
    T.assertEqual(up() + hid(), 0, "closed since")

    ns, S, up = login()
    ns.RunSkinVerb()
    local before = up()
    S.RunIdle("RatingMaster:skinPicker")
    T.assertEqual(up(), before, "opened since: it is not shown anew")
end)
