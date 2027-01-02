-- tests/test_compat.lua — core/Compat.lua: the client questions routed to
-- LibKa0s-Compat-1.0, the combat read and the secret guard (compat, clients-§3).
local T = _G.RTM_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

test("compat: the client key matches the kit profile this run loads", function()
    -- red under: a stub that reads the wrong WOW_PROJECT_* constant
    assertEqual(NS.Compat.ClientKey(), T.forever and "forever" or "retail")
    assertEqual(NS.Compat.IsForever(), T.forever)
    assertEqual(NS.Compat.IsRetail(), not T.forever)
end)

test("compat: ForClient reads a declaration for this client, and refuses an unknown one", function()
    assertEqual(NS.Compat.ForClient(nil), true)
    assertEqual(NS.Compat.ForClient({ "forever" }), T.forever)
    assertEqual(NS.Compat.ForClient({ "retail" }), not T.forever)
    assertTrue(not pcall(NS.Compat.ForClient, { "classic" }), "an unknown token raises")
end)

test("compat: the combat read answers a plain boolean, and the API's absence answers no", function()
    local real = M.InCombatLockdown
    M.InCombatLockdown = function() return true end
    local on = NS.Compat.InCombatLockdown()
    M.InCombatLockdown = nil
    -- red under: a read that calls an absent global
    local ok, absent = pcall(NS.Compat.InCombatLockdown)
    M.InCombatLockdown = real
    assertEqual(on, true)
    assertTrue(ok, tostring(absent))
    assertEqual(absent, false)
end)

test("compat: Call keeps every return in its place, whatever nils sit between them", function()
    local holes = {}
    rawset(_G, "PlantedCall", function() return unpack(holes, 1, holes.n) end)
    holes = { nil, 2, nil, n = 3 }
    local status, short = NS.Compat.Call("PlantedCall")
    holes = { n = 18, [17] = "craft" }
    for i = 1, 15 do holes[i] = i end
    local _, long = NS.Compat.Call("PlantedCall")
    rawset(_G, "PlantedCall", function() error("planted", 0) end)
    local failed, message = NS.Compat.Call("PlantedCall")
    rawset(_G, "PlantedCall", nil)
    assertEqual(status, "ok")
    assertEqual(short.n, 3)
    -- red under: table.remove(out, 1) to drop the status, which trusts the length of a list with holes
    assertEqual(short[2], 2)
    assertEqual(short[3], nil)
    assertEqual(long.n, 18)
    assertEqual(long[15], 15)
    assertEqual(long[17], "craft")
    assertEqual(long[18], nil)
    assertEqual(failed, "error")
    assertEqual(message[1], "planted")
end)

test("compat: the guard tells a secret from a plain value", function()
    local restore = T.installSecretValue(M)
    local secret, plain, none = NS.Compat.IsSecret(T.secret(13)), NS.Compat.IsSecret(13), NS.Compat.IsSecret(nil)
    restore()
    -- red under: a guard that answers no for everything
    assertEqual(secret, true)
    assertEqual(plain, false)
    assertEqual(none, false)
end)

test("compat: a hidden value from the library's reads is no answer", function()
    local ns, m = dofile("tests/character.lua")("forever")
    local reads = m.LibStub("LibKa0s-Verdict-1.0").Reads
    local tree, role = reads.PlayerTalentTree, reads.PlayerRole
    local function ask(hide)
        reads.PlayerTalentTree = function() return hide({ index = 2 }) end
        reads.PlayerRole = function() return hide("TANK") end
        local okTree, gotTree = pcall(ns.Compat.TalentTree)
        local okRole, gotRole = pcall(ns.Compat.PlayedRole)
        return okTree, gotTree, okRole, gotRole
    end
    local restore = T.installSecretValue(m)
    local _, plainTree, _, plainRole = ask(function(value) return value end)
    local okTree, gotTree, okRole, gotRole = ask(T.secret)
    local treeNone, roleNone = rawequal(gotTree, nil), rawequal(gotRole, nil)
    restore()
    reads.PlayerTalentTree, reads.PlayerRole = tree, role
    assertEqual(plainTree, 2, "precondition: a plain one comes through")
    assertEqual(plainRole, "TANK")
    -- red under: a read in core/CompatPawn.lua that does not ask Compat.IsSecret
    assertTrue(okTree and okRole, "nothing was done to the hidden one")
    assertTrue(treeNone, "the tree is not known")
    assertTrue(roleNone, "nor the role")
end)

test("compat: an item's name and quality are plain or absent, and so is a quality's color", function()
    local ns, m = dofile("tests/character.lua")("retail")
    local info
    m.C_Item = { GetItemInfo = function() return unpack(info, 1, 16) end }
    info = { "Vest", "link", 3 }
    local facts = ns.Compat.ItemFacts("link")
    assertEqual(facts.name, "Vest")
    assertEqual(facts.quality, 3)
    info = { "", "link" }
    facts = ns.Compat.ItemFacts("link")
    assertEqual(facts.name, nil, "red under: a heading that ends in nothing")
    assertEqual(facts.quality, nil)
    m.ITEM_QUALITY_COLORS = nil
    assertEqual(ns.Compat.QualityColor(3), nil)
    local restore = T.installSecretValue(m)
    m.ITEM_QUALITY_COLORS = { [2] = { r = 0, g = 1, b = 0 }, [3] = { r = T.secret(0), g = 0, b = 1 } }
    info = { "Vest", "link", T.secret(3) }
    local quality, shown, hidden = ns.Compat.ItemFacts("link").quality, select("#", ns.Compat.QualityColor(2)), ns.Compat.QualityColor(3)
    info = { T.secret("Vest"), "link", 3 }
    local none, why = ns.Compat.ItemFacts("link")
    restore()
    assertEqual(quality, nil)
    assertEqual(shown, 3)
    assertEqual(hidden, nil)
    assertEqual(none, nil)
    assertEqual(why, "secret")
    assertEqual(ns.Compat.QualityColor(nil), nil)
end)

test("compat_ellesmere_colors: EllesmereUI's Color Stats counts as on only when it says so itself", function()
    local ns, m = T.newAddon()
    local function with(entry)
        m.EllesmereUI = entry
        return ns.Compat.EllesmereColors()
    end
    local function stats(get) return { _SimplifiedStats = { Get = get } } end
    local asked
    assertEqual(with(nil), false)
    assertEqual(with("text"), false)
    assertEqual(with({}), false)
    assertEqual(with({ _SimplifiedStats = true }), false)
    assertEqual(with(stats("no function")), false)
    -- red under: an error of another addon's on every hover
    assertEqual(with(stats(function() error("renamed") end)), false)
    assertEqual(with(stats(function() return 1 end)), false)
    assertEqual(with(stats(function() return false end)), false)
    assertEqual(with(stats(function(key) asked = key return true end)), true)
    assertEqual(asked, "colors")
end)

test("compat: every member is named in docs/compat-layer.md", function()
    local file = assert(io.open("docs/compat-layer.md", "rb"))
    local page = file:read("*a")
    file:close()
    local missing = {}
    for name, member in pairs(NS.Compat) do
        if type(member) == "function" and not page:find("%f[%w]" .. name .. "%f[%W]") then missing[#missing + 1] = name end
    end
    table.sort(missing)
    -- red under: a new member without its row
    assertEqual(table.concat(missing, " "), "")
end)
