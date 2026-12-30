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

test("compat: the guard tells a secret from a plain value", function()
    local restore = T.installSecretValue(M)
    local secret, plain, none = NS.Compat.IsSecret(T.secret(13)), NS.Compat.IsSecret(13), NS.Compat.IsSecret(nil)
    restore()
    -- red under: a guard that answers no for everything
    assertEqual(secret, true)
    assertEqual(plain, false)
    assertEqual(none, false)
end)
