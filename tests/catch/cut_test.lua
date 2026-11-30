-- Catch.lua judges a cast without loot (specs/032-honest-misses, research R1): a fish line of the game or a stop at the
-- channel's end (1 s margin) is a miss, an unknown end is a miss, any other early stop is a cast cut short.
-- FISH_MISSED still fires for every cast without loot; listeners ask ns.Catch.IsCut(castID).

load_addon()

local missed = {}
ns.On("FISH_MISSED", function(castID) table.insert(missed, castID) end)

-- Starts a cast whose channel ends 30 s from now; returns its number and the end in ms.
local function start()
    local endMS = GetTime() * 1000 + 30000
    channel_info = { "Fishing", "", 0, GetTime() * 1000, endMS, false, false, 7620 }
    ns.Fire("FISHING_CAST_START", 7620)
    return ns.GetFishingCastID(), endMS
end

local function stop()
    channel_info = nil
    ns.Fire("FISHING_CAST_STOP", 7620)
end

-- Moves the clock to `ms` (GetTime() * 1000) exactly.
local function at(ms)
    advance(ms / 1000 - GetTime())
end

test("an early stop with no loot and no fish line is cut short; FISH_MISSED still fires once", function()
    missed = {}
    local id = start()
    advance(5)
    stop()
    advance(2)
    eq(#missed, 1, "one FISH_MISSED")
    eq(missed[1], id, "for that cast")
    eq(ns.Catch.IsCut(id), true, "cut short")
end)

test("a fish line before the stop makes it a miss", function()
    local id = start()
    advance(3)
    fire("UI_INFO_MESSAGE", 417, ERR_FISH_NOT_HOOKED)
    stop()
    advance(2)
    eq(ns.Catch.IsCut(id), false, "a miss")
end)

test("a stop within 1 s of the end or after it ran out: a miss; 1.001 s before the end: cut", function()
    local id, endMS = start()
    at(endMS - 999)
    stop()
    advance(2)
    eq(ns.Catch.IsCut(id), false, "999 ms before the end")
    id, endMS = start()
    at(endMS + 1700)
    stop()
    advance(2)
    eq(ns.Catch.IsCut(id), false, "1.7 s after the end")
    id, endMS = start()
    at(endMS - 1001)
    stop()
    advance(2)
    eq(ns.Catch.IsCut(id), true, "1001 ms before the end")
end)

test("an unknown end is a miss: no channel info, or a secret end", function()
    channel_info = nil
    ns.Fire("FISHING_CAST_START", 7620)
    local id = ns.GetFishingCastID()
    advance(5)
    stop()
    advance(2)
    eq(ns.Catch.IsCut(id), false, "no channel info")
    local secret = GetTime() * 1000 + 30000
    secret_values[secret] = true
    channel_info = { "Fishing", "", 0, GetTime() * 1000, secret, false, false, 7620 }
    ns.Fire("FISHING_CAST_START", 7620)
    id = ns.GetFishingCastID()
    advance(5)
    stop()
    advance(2)
    secret_values[secret] = nil
    eq(ns.Catch.IsCut(id), false, "a secret end")
end)

test("loot within the grace time stays a catch", function()
    missed = {}
    local id = start()
    advance(5)
    loot = { fishing = true, items = { { 6303, 1 } } }
    fire("LOOT_READY")
    loot = nil
    stop()
    advance(2)
    eq(#missed, 0, "no FISH_MISSED")
    eq(ns.Catch.IsCut(id), false, "not cut")
end)

test("a recast in the same frame keeps the old cast's end; a line of the new cast does not make the old one a miss",
    function()
        local first = start()
        advance(5)
        stop()
        local second = start() -- the new channel starts in the same frame, its end 30 s from now
        fire("UI_INFO_MESSAGE", 417, ERR_FISH_NOT_HOOKED) -- the new cast's press
        stop()
        advance(2)
        eq(ns.Catch.IsCut(first), true, "the first cast was cut short")
        eq(ns.Catch.IsCut(second), false, "the second one was answered by the game")
    end)

test("IsCut answers for the last 10 judged casts, false for older ones", function()
    local first = start()
    advance(5)
    stop()
    advance(2)
    eq(ns.Catch.IsCut(first), true, "judged")
    for _ = 1, 11 do
        cut_cast()
    end
    eq(ns.Catch.IsCut(first), false, "forgotten")
    eq(ns.Catch.IsCut(ns.GetFishingCastID()), true, "the last one")
end)

test("a channel picked up after a /reload reads its end and is judged by the same rule", function()
    channel_info = { "Fishing", "", 0, GetTime() * 1000 - 3000, GetTime() * 1000 + 27000, false, false, 7620 }
    enter_fishing_mode() -- Action.Enable fires FISHING_CAST_START for the running channel
    local id = ns.GetFishingCastID()
    advance(4)
    stop()
    advance(2)
    eq(ns.Catch.IsCut(id), true, "cut short")
    ns.Mode.Exit()
end)

test("Describe lists the last 5 judged casts, newest first", function()
    local id, endMS = start()
    at(endMS + 1700)
    stop()
    advance(2)
    local lines = ns.Catch.Describe()
    eq(lines[1], ("cast %d: miss, stop +1700 ms to the end"):format(id), "a channel that ran out")
    id = start()
    advance(3)
    fire("UI_INFO_MESSAGE", 417, ERR_FISH_NOT_HOOKED)
    advance(0.1)
    stop()
    advance(2)
    lines = ns.Catch.Describe()
    eq(lines[1], ("cast %d: miss, stop -26900 ms to the end, fish line"):format(id), "a press too early")
    channel_info = nil
    ns.Fire("FISHING_CAST_START", 7620)
    id = ns.GetFishingCastID()
    advance(4)
    loot = { fishing = true, items = { { 6303, 1 } } }
    fire("LOOT_READY")
    loot = nil
    stop()
    advance(2)
    lines = ns.Catch.Describe()
    eq(lines[1], ("cast %d: catch, end unknown"):format(id), "a catch without a known end")
    for _ = 1, 6 do
        cut_cast(5)
    end
    lines = ns.Catch.Describe()
    eq(#lines, 5, "five lines")
    eq(lines[1], ("cast %d: cut, stop -25000 ms to the end"):format(ns.GetFishingCastID()), "the newest first")
end)

-- Review round 1: a channel the game shortens (pushback from a hit, UNIT_SPELLCAST_CHANNEL_UPDATE) and then runs out
-- at its new end is the game's end, so a miss, not a cast cut short.
test("a channel shortened by the game and then run out is a miss", function()
    local id, endMS = start()
    advance(10)
    channel_info = { "Fishing", "", 0, endMS - 30000, endMS - 8000, false, false, 7620 } -- 8 s taken off
    fire("UNIT_SPELLCAST_CHANNEL_UPDATE", "player", nil, 7620)
    at(endMS - 8000 + 300)
    stop()
    advance(2)
    eq(ns.Catch.IsCut(id), false, "it ran out at its new end")
end)

-- Review round 3: a catch's line in /okf debug gives the channel's stop against its end, not the moment of the loot.
test("Describe gives a catch's stop, not its loot moment", function()
    local id, endMS = start()
    at(endMS - 20000)
    loot = { fishing = true, items = { { 6303, 1 } } }
    fire("LOOT_READY")
    loot = nil
    at(endMS - 19800) -- the stop comes 200 ms after the loot
    stop()
    advance(2)
    eq(ns.Catch.Describe()[1], ("cast %d: catch, stop -19800 ms to the end"):format(id), "the stop")
end)

-- Review round 5: in game the stop comes first and the loot right after it (the spike of 2026-11-30, case 1); the
-- catch's line still gives the stop.
test("Describe gives a catch's stop when the loot comes after the stop, as in game", function()
    local id, endMS = start()
    at(endMS - 11517)
    stop()
    advance(0.25)
    loot = { fishing = true, items = { { 6303, 1 } } }
    fire("LOOT_READY")
    loot = nil
    advance(2)
    eq(ns.Catch.Describe()[1], ("cast %d: catch, stop -11517 ms to the end"):format(id), "the stop, not the loot")
end)
