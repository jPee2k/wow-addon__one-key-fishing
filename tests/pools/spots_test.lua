-- Pools/Knowledge.lua: the spots of a map from the bundled, shared and own points (spec 040, research R10, R11).

load_addon()

local Pools = ns.Pools
local P = Pools.private
local MAP = 9001 -- a test map of 1000 by 1000 yards: 0.001 of the map is one yard
map_world_sizes[MAP] = { 1000, 1000 }

local A, B = 1, 2 -- the masks of the first two kinds of ORDER (180184, 180248)

local function Bundled(flat, fn)
    with({ { ns.GameData.PoolSpots, MAP, flat } }, fn)
end

local function Reset()
    Pools.SetShared(nil, nil, nil)
    ns.db.pools.points = {}
    P.Changed()
end

test("KindIDs gives the kinds of a mask in ORDER", function()
    same(Pools.KindIDs(A + B), { 180184, 180248 })
    same(Pools.KindIDs(0), {})
    same(Pools.KindIDs(2 ^ 16), { 180712 })
end)

test("a map without spots or without a size gives an empty list", function()
    Reset()
    same(Pools.Spots(MAP), {})
    eq(Pools.HasSpots(MAP), false)
    Bundled({ 500, 500, A }, function()
        eq(#Pools.Spots(9002), 0, "no size")
    end)
end)

test("bundled points within 8 yards merge into one faint spot and join their kinds", function()
    Reset()
    Bundled({ 500, 500, A, 505, 500, B, 600, 600, A }, function()
        P.Changed()
        local spots = Pools.Spots(MAP)
        eq(#spots, 2)
        eq(spots[1].x, 0.5, "the first position wins")
        eq(spots[1].mask, A + B)
        eq(spots[1].confirmed, false, "bundled only")
        same(spots[1].sources, { bundled = true })
        eq(Pools.HasSpots(MAP), true)
    end)
end)

test("a shared spot confirms the bundled one near it and stands alone elsewhere", function()
    Reset()
    Bundled({ 500, 500, A }, function()
        local before = Pools.Stamp()
        Pools.SetShared({}, { [MAP] = { 503, 500, B, 800, 800, A } })
        assert(Pools.Stamp() > before, "the stamp rises")
        local spots = Pools.Spots(MAP)
        eq(#spots, 2)
        eq(spots[1].x, 0.5, "the bundled position wins")
        eq(spots[1].mask, A + B)
        eq(spots[1].confirmed, true)
        same(spots[1].sources, { bundled = true, shared = true })
        eq(spots[2].confirmed, true, "a shared spot alone")
    end)
end)

test("the same shared knowledge again changes nothing", function()
    Reset()
    local fired = 0
    ns.On("POOLS_CHANGED", function() fired = fired + 1 end)
    Pools.SetShared({}, { [MAP] = { 100, 100, A } })
    local stamp = Pools.Stamp()
    Pools.SetShared({}, { [MAP] = { 100, 100, A } })
    eq(Pools.Stamp(), stamp)
    eq(fired, 1)
end)

test("the seed's blocklist hides a bundled spot", function()
    Reset()
    Bundled({ 500, 500, A, 700, 700, A }, function()
        Pools.SetShared({}, {}, { spots = { [MAP] = { 502, 501 } } })
        local spots = Pools.Spots(MAP)
        eq(#spots, 1)
        eq(spots[1].x, 0.7)
    end)
end)

test("an own point on a known spot confirms it; a new one counts from its second catch", function()
    Reset()
    Bundled({ 500, 500, A }, function()
        ns.db.pools.points[MAP] = { { x = 0.504, y = 0.5, mask = B, n = 1, known = true },
            { x = 0.2, y = 0.2, mask = A, n = 1 } }
        P.Changed()
        local spots = Pools.Spots(MAP)
        eq(#spots, 1, "the lone point with n 1 is no spot")
        eq(spots[1].confirmed, true)
        eq(spots[1].mask, A + B)
        same(spots[1].sources, { bundled = true, own = true })
        ns.db.pools.points[MAP][2].n = 2
        P.Changed()
        eq(#Pools.Spots(MAP), 2)
        eq(Pools.Spots(MAP)[2].confirmed, true)
    end)
end)

test("NearestSpot gives the nearest spot and its yards", function()
    Reset()
    Bundled({ 500, 500, A, 600, 500, B }, function()
        P.Changed()
        local spot, yards = Pools.NearestSpot(MAP, 0.58, 0.5)
        eq(spot.mask, B)
        near(yards, 20)
        eq(Pools.NearestSpot(9002, 0.5, 0.5), nil, "no spots")
    end)
end)

---------------------------------------------------------------------------
-- The own points (research R11)
---------------------------------------------------------------------------
test("a pool catch marks the geometry's spot, and again adds to it", function()
    Reset()
    local start = { mapID = MAP, x = 0.5, y = 0.52, facing = 0 }
    local spot = { x = 0.5, y = 0.5 }
    local stamp = Pools.Stamp()
    local fired = 0
    ns.On("POOLS_CHANGED", function() fired = fired + 1 end)
    P.MarkPoint(start, { 180184 }, spot)
    P.MarkPoint(start, { 180248 }, spot)
    eq(fired, 2, "POOLS_CHANGED once per mark")
    local points = ns.db.pools.points[MAP]
    eq(#points, 1)
    eq(points[1].n, 2)
    eq(points[1].known, true)
    eq(points[1].mask, A + B)
    eq(points[1].x, 0.5)
    assert(Pools.Stamp() > stamp, "the stamp rises")
end)

test("without a spot the point lies 15 yards ahead and the estimates average", function()
    Reset()
    -- facing 0 is north (-y): 15 yards ahead of 0.5, 0.5 is 0.5, 0.485
    P.MarkPoint({ mapID = MAP, x = 0.5, y = 0.5, facing = 0 }, { 180184 })
    local point = ns.db.pools.points[MAP][1]
    near(point.x, 0.5)
    near(point.y, 0.485)
    eq(point.known, nil)
    -- facing pi / 2 turns counterclockwise to the west (-x): from 0.517, 0.483 the estimate is 0.502, 0.483
    P.MarkPoint({ mapID = MAP, x = 0.517, y = 0.483, facing = math.pi / 2 }, { 180184 })
    eq(#ns.db.pools.points[MAP], 1, "the second estimate lies within 8 yards")
    near(point.x, (0.5 + 0.502) / 2)
    near(point.y, (0.485 + 0.483) / 2)
    eq(point.n, 2)
end)

test("an estimate near a known spot takes the spot's position", function()
    Reset()
    Bundled({ 500, 480, A }, function()
        P.Changed()
        P.MarkPoint({ mapID = MAP, x = 0.5, y = 0.5, facing = 0 }, { 180184 })
        local point = ns.db.pools.points[MAP][1]
        eq(point.x, 0.5)
        eq(point.y, 0.48)
        eq(point.known, true)
    end)
end)

test("no point without a map position, a map size or a facing", function()
    Reset()
    P.MarkPoint({ mapID = MAP, facing = 0 }, { 180184 })
    P.MarkPoint({ mapID = 9002, x = 0.5, y = 0.5, facing = 0 }, { 180184 })
    local stamp = Pools.Stamp()
    P.MarkPoint({ mapID = MAP, x = 0.5, y = 0.5 }, { 180184 })
    same(ns.db.pools.points, {})
    eq(Pools.Stamp(), stamp, "nothing changed, no stamp")
end)

test("the own points stay within MAX_OWN_POINTS, the least used first out", function()
    Reset()
    with({ { P, "MAX_OWN_POINTS", 3 } }, function()
        ns.db.pools.points[MAP] = { { x = 0.1, y = 0.1, mask = A, n = 5 }, { x = 0.2, y = 0.2, mask = A, n = 1 },
            { x = 0.3, y = 0.3, mask = A, n = 4 } }
        P.MarkPoint({ mapID = MAP, x = 0.9, y = 0.9, facing = 0 }, { 180184 }, { x = 0.9, y = 0.9 })
        local points = ns.db.pools.points[MAP]
        eq(#points, 3)
        eq(points[1].n, 5)
        eq(points[2].n, 4)
        eq(points[3].x, 0.9, "the new point stays")
    end)
end)

test("a new point is never the one the limit drops, so it can reach its second catch", function()
    Reset()
    with({ { P, "MAX_OWN_POINTS", 2 } }, function()
        ns.db.pools.points[MAP] = { { x = 0.1, y = 0.1, mask = A, n = 2 }, { x = 0.2, y = 0.2, mask = A, n = 2 } }
        P.MarkPoint({ mapID = MAP, x = 0.9, y = 0.9, facing = 0 }, { 180184 }, { x = 0.9, y = 0.9 })
        P.MarkPoint({ mapID = MAP, x = 0.9, y = 0.9, facing = 0 }, { 180184 }, { x = 0.9, y = 0.9 })
        local points = ns.db.pools.points[MAP]
        eq(#points, 2)
        eq(points[2].x, 0.9, "the new point stays")
        eq(points[2].n, 2, "its second catch counts")
    end)
end)
