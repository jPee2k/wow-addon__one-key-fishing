-- Pools/Knowledge.lua (specs/044-performance, research R7): a map's spots are built again only when its own knowledge
-- changed, and a build asks the game for the map's size once.

load_addon()

local Pools, P = ns.Pools, ns.Pools.private
local MAP, OTHER, UNSIZED = 9001, 9003, 9002
map_world_sizes[MAP], map_world_sizes[OTHER] = { 1000, 1000 }, { 1000, 1000 }
local A, B = 1, 2 -- the masks of 180184 and 180248
local bundled = ns.GameData.PoolSpots
bundled[MAP] = { 500, 500, A, 700, 700, B }
bundled[OTHER] = { 200, 200, A }
bundled[UNSIZED] = { 300, 300, A }

local fired = 0
ns.On("POOLS_CHANGED", function() fired = fired + 1 end)

local function Reset()
    ns.db.pools.points = {}
    Pools.SetShared(nil, nil, nil)
    P.Changed()
    fired = 0
end

local function Mark(mapID, ids, x, y)
    P.MarkPoint({ mapID = mapID, x = x, y = y, facing = 0 }, ids, { x = x, y = y })
end

-- What fn does to the lists of MAP and OTHER, the message and the stamp.
local function Effect(fn)
    local map, other, stamp = Pools.Spots(MAP), Pools.Spots(OTHER), Pools.Stamp()
    fired = 0
    fn()
    return { map = Pools.Spots(MAP) ~= map, other = Pools.Spots(OTHER) ~= other, fired = fired,
        stamp = Pools.Stamp() > stamp }
end

local REBUILT = { map = true, other = false, fired = 1, stamp = true }

test("a catch drops its own map's list only; one that only confirms drops none and moves the stamp", function()
    Reset()
    same(Effect(function() Mark(MAP, { 180184 }, 0.5, 0.5) end), REBUILT, "the first catch")
    same(Effect(function() Mark(MAP, { 180184 }, 0.5, 0.5) end), REBUILT, "the second")
    same(Effect(function() Mark(MAP, { 180184 }, 0.5, 0.5) end), { map = false, other = false, fired = 0,
        stamp = true }, "the third")
    eq(ns.db.pools.points[MAP][1].n, 3)
    eq(Pools.OwnKnowledge().s[1].v, 3, "the record's knowledge has the count")
    same(Effect(function() Mark(MAP, { 180248 }, 0.5, 0.5) end), REBUILT, "a new kind")
    eq(Pools.Spots(MAP)[1].mask, A + B)
end)

test("an estimate moves with each catch and becomes known at a spot", function()
    Reset()
    local start = { mapID = MAP, x = 0.3, y = 0.3, facing = 0 }
    P.MarkPoint(start, { 180184 })
    same(Effect(function() P.MarkPoint(start, { 180184 }) end), REBUILT, "its second catch")
    eq(#Pools.Spots(MAP), 3)
    same(Effect(function() P.MarkPoint(start, { 180184 }, { x = 0.3, y = 0.285 }) end), REBUILT, "known now")
end)

test("a known point whose spot went away becomes one with its second catch", function()
    Reset()
    Pools.SetShared({}, { [MAP] = { 100, 100, A } })
    Mark(MAP, { 180184 }, 0.1, 0.1)
    Pools.SetShared(nil, nil, nil)
    eq(#Pools.Spots(MAP), 2, "one catch and no spot")
    same(Effect(function() Mark(MAP, { 180184 }, 0.1, 0.1) end), REBUILT)
    eq(#Pools.Spots(MAP), 3)
end)

test("a point the limit takes from another map drops that map's list too, with one message", function()
    Reset()
    with({ { P, "MAX_OWN_POINTS", 1 } }, function()
        Mark(OTHER, { 180184 }, 0.2, 0.2)
        eq(Pools.Spots(OTHER)[1].confirmed, true)
        same(Effect(function() Mark(MAP, { 180184 }, 0.5, 0.5) end), { map = true, other = true, fired = 1,
            stamp = true })
        eq(Pools.Spots(OTHER)[1].confirmed, false)
    end)
end)

test("the shared knowledge drops every map", function()
    Reset()
    same(Effect(function() Pools.SetShared({}, { [MAP] = { 500, 500, A } }) end), { map = true, other = true,
        fired = 1, stamp = true })
end)

test("one build asks the map's size once and calls P.Yards never", function()
    Reset()
    Pools.SetShared({}, { [MAP] = { 503, 500, B, 800, 800, A } }, { spots = { [MAP] = { 700, 700 } } })
    ns.db.pools.points[MAP] = { { x = 0.9, y = 0.9, mask = A, n = 2 } }
    P.Changed()
    local sizes, yards = 0, 0
    local size = C_Map.GetMapWorldSize
    with({ { C_Map, "GetMapWorldSize", function(...)
        sizes = sizes + 1
        return size(...)
    end }, { P, "Yards", function() yards = yards + 1 end } }, function()
        eq(#Pools.Spots(MAP), 3, "one bundled, one shared, one own; one blocked")
        eq(sizes, 1)
        local spot, distance = Pools.NearestSpot(MAP, 0.5, 0.51)
        eq(spot, Pools.Spots(MAP)[1])
        near(distance, 10)
    end)
    eq(yards, 0)
end)

test("a map whose size the game does not give yet keeps no list", function()
    Reset()
    eq(#Pools.Spots(UNSIZED), 0)
    eq(Pools.NearestSpot(UNSIZED, 0.3, 0.3), nil)
    map_world_sizes[UNSIZED] = { 1000, 1000 }
    eq(#Pools.Spots(UNSIZED), 1)
end)
