-- tests/fake_pawn.lua — a made-up Pawn for test_score.lua and test_answer.lua: only the public functions this addon
-- and LibKa0s-Verdict-1.0 call, answering from a table. None of it is Pawn's code.
--
--   fakePawn(m, pawn)   pawn = { loading = bool,
--                                values = { [link] = { [scale] = { with enchants, without } } },
--                                scales = { [name] = PawnCommon.Scales row }, starter = { [index] = name },
--                                worth = { [scale] = { [Pawn's name] = n } } }
--                       and it counts the items it is asked for in pawn.asked
return function(m, pawn)
    pawn.asked = 0
    m.PawnIsReady = function() return not pawn.loading end
    m.PawnGetItemData = function(link)
        pawn.asked = pawn.asked + 1
        return pawn.values[link] and { link = link } or nil
    end
    m.PawnGetSingleValueFromItem = function(item, scale)
        local value = pawn.values[item.link][scale] or { 0, 0 }
        return value[1], value[2]
    end
    m.PawnGetItemValue = function(stats, level, sockets, scale)
        if level or sockets then error("nothing here has a level or a socket") end
        local sum = 0
        for name, n in pairs(stats) do sum = sum + n * ((pawn.worth and pawn.worth[scale] or {})[name] or 0) end
        return sum
    end
    m.PawnCommon = { Scales = pawn.scales or {} }
    m.PawnIsScaleVisible = function(name) return pawn.scales[name].shown == true end
    m.PawnFindScaleForSpec = function(_, index) return pawn.starter and pawn.starter[index] end
    m.PawnUIFrame = { HookScript = function(_, _, fn) pawn.close = fn end }
end
