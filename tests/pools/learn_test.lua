-- Pools/Knowledge.lua P.Learn and Pools/Judge.lua (spec 040, research R7): a name no table holds, hovered before a
-- certain cast whose kinds are of one name group, gains a visit per spot (one spot counts once); two visits learn it
-- for the client's locale, a visit for another group drops it for good; at most 64 names per locale.

player_map_id = 1421 -- Silverpine Forest: Raw Sagefish proves Sagefish School (180656), group { 180656, 180663 }
map_world_sizes[1421] = { 1000, 1000 }
map_world_sizes[1447] = { 1000, 1000 }
player_map_position = { 0.5, 0.5 }
player_facing = 0
fishing_rank = 300
load_addon()
set_realm_clock(1800000000)

local Pools = ns.Pools
local P = Pools.private
local SAGEFISH, ELEMENTAL = 21071, 7070
local NAME = "Strange School"
local FOLDED = ns.FoldCase(NAME)

enter_fishing_mode()

local function Hover(name)
    world_cursor = { type = 4, lines = { { leftText = name } } }
    P.Read()
    world_cursor = nil
end

local function At(mapID, x)
    player_map_id, player_map_position = mapID, { x, 0.5 }
end

local function Entry()
    return ns.db.pools.names.enUS and ns.db.pools.names.enUS[FOLDED]
end

local function Reset()
    ns.db.pools.names, ns.db.pools.points = {}, {}
    P.Changed()
    P.ClearHover()
    At(1421, 0.5)
    advance(60)
end

test("an unknown name is no hover but a candidate's hover", function()
    Reset()
    Hover(NAME)
    eq(P.Hover(), nil)
    eq(P.UnknownHover().name, NAME)
end)

test("one visit does not learn; two casts on one spot are one visit", function()
    Reset()
    Hover(NAME)
    fish_cast({ { SAGEFISH, 1 } })
    eq(Entry().v, 1)
    same(Entry().ids, { 180656, 180663 }, "the name group")
    Hover(NAME)
    fish_cast({ { SAGEFISH, 1 } })
    eq(Entry().v, 1, "the same spot")
    eq(Entry().learned, nil)
    eq(P.LookupName(NAME), nil)
end)

test("a visit on a second spot learns the name, which then makes hovers; POOLS_CHANGED fires", function()
    local fired = 0
    ns.On("POOLS_CHANGED", function() fired = fired + 1 end)
    At(1421, 0.56) -- 60 yards east: another square
    P.ClearHover()
    Hover(NAME)
    fish_cast({ { SAGEFISH, 1 } })
    eq(Entry().learned, true)
    eq(Entry().v, 2)
    assert(fired >= 1, "POOLS_CHANGED")
    local ids, source = P.LookupName(NAME)
    same(ids, { 180656, 180663 })
    eq(source, "learned")
    Hover(NAME)
    same(P.Hover().ids, { 180656 }, "narrowed to the zone")
end)

test("the same spot never counts twice, even hours later (an object beside the water such as a Fishing Hut)", function()
    Reset()
    Hover(NAME)
    fish_cast({ { SAGEFISH, 1 } })
    advance(1801)
    Hover(NAME)
    fish_cast({ { SAGEFISH, 1 } })
    eq(Entry().v, 1)
    eq(Entry().learned, nil)
end)

test("the same place stays one visit after the own catches made a spot there", function()
    Reset()
    Hover(NAME)
    fish_cast({ { SAGEFISH, 1 } }) -- visit 1; the own point there has one catch
    P.ClearHover()
    fish_cast({ { SAGEFISH, 1 } }) -- sticky: the own point's second catch makes it a spot
    assert(#ns.Pools.Spots(1421) > 0, "a spot now")
    advance(1801)
    Hover(NAME)
    fish_cast({ { SAGEFISH, 1 } })
    eq(Entry().v, 1)
end)

test("a visit for another group drops the candidate for good", function()
    Reset()
    Hover(NAME)
    fish_cast({ { SAGEFISH, 1 } })
    At(1447, 0.5) -- Azshara: Elemental Water proves Patch of Elemental Water, another group
    P.ClearHover()
    Hover(NAME)
    fish_cast({ { ELEMENTAL, 1 } })
    eq(Entry().other, true)
    eq(Entry().ids, nil)
    At(1421, 0.3)
    P.ClearHover()
    Hover(NAME)
    fish_cast({ { SAGEFISH, 1 } })
    At(1421, 0.7)
    P.ClearHover()
    Hover(NAME)
    fish_cast({ { SAGEFISH, 1 } })
    eq(Entry().learned, nil, "never learned")
end)

test("no visit without a certain cast, or when a known hover came after the unknown one", function()
    Reset()
    Hover(NAME)
    fish_cast({ { 6303, 1 } }) -- Raw Slitherskin Mackerel: open water
    eq(Entry(), nil, "not certain")
    Hover(NAME)
    advance(1)
    Hover("Sagefish School")
    fish_cast({ { SAGEFISH, 1 } })
    eq(Entry(), nil, "the known pool explains the catch")
end)

test("no visit when a valid hover of a known pool that holds the item explains the catch (a Fishing Rack)", function()
    Reset()
    Hover("Sagefish School")
    Hover(NAME) -- the mouse then rests on another object
    fish_cast({ { SAGEFISH, 1 } })
    eq(Entry(), nil, "no visit")
    At(1421, 0.56)
    P.ClearHover()
    Hover("Oily Blackmouth School") -- a known pool whose table does not hold Raw Sagefish explains nothing
    Hover(NAME)
    fish_cast({ { SAGEFISH, 1 } })
    eq(Entry().v, 1)
end)

test("at most 64 names per locale, the oldest dropped", function()
    Reset()
    for i = 1, 65 do
        P.Learn({ name = "Pool " .. i, folded = "pool " .. i }, { 180656 },
            { mapID = 1421, x = 0.5, y = 0.5, facing = 0 })
        advance(1)
    end
    eq(ns.CountKeys(ns.db.pools.names.enUS), 64)
    eq(ns.db.pools.names.enUS["pool 1"], nil, "the oldest")
    assert(ns.db.pools.names.enUS["pool 65"], "the newest")
end)

test("the 64 limit drops candidates before a learned name, however old it is", function()
    Reset()
    ns.db.pools.names.enUS = { ["old pool"] = { name = "Old Pool", ids = { 180656 }, v = 2, learned = true, last = 1 } }
    for i = 1, 64 do
        P.Learn({ name = "Junk " .. i, folded = "junk " .. i }, { 180656 },
            { mapID = 1421, x = 0.5, y = 0.5, facing = 0 })
        advance(1)
    end
    eq(ns.CountKeys(ns.db.pools.names.enUS), 64)
    assert(ns.db.pools.names.enUS["old pool"], "the learned name stays")
    eq(ns.db.pools.names.enUS["junk 1"], nil, "the oldest candidate goes")
end)

test("OwnKnowledge: the learned names and the used own points, within the record's rules", function()
    Reset()
    eq(Pools.OwnKnowledge(), nil, "nothing to tell")
    ns.db.pools.names.enUS = { [FOLDED] = { name = NAME, ids = { 180656, 180663 }, v = 2, learned = true, last = 5 },
        ["other"] = { name = "Other", ids = { 180656 }, v = 1, last = 6 } }
    ns.db.pools.points[1421] = { { x = 0.51234, y = 0.5, mask = 2 ^ 5, n = 2 },
        { x = 0.6, y = 0.6, mask = 2 ^ 5, n = 1 }, { x = 0.7, y = 0.7, mask = 2 ^ 5, n = 1, known = true } }
    local k = Pools.OwnKnowledge()
    same(k.n, { { l = "enUS", t = NAME, i = { 180656, 180663 }, v = 2 } }, "only the learned name")
    same(k.s, { { m = 1421, x = 5123, y = 5000, i = { 180656 }, v = 2 },
        { m = 1421, x = 7000, y = 7000, i = { 180656 }, v = 1 } }, "n >= 2 or known, the most used first")
    eq(ns.CatchDB.private.CheckKnowledge(k), true, "it passes the record's check")
end)
