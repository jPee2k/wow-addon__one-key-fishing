-- Pools/Judge.lua: the spots ahead of a cast (spec 040, research R5).

map_world_sizes[1446] = { 6900, 4600 }
load_addon()

local Pools = ns.Pools
local P = Pools.private
local MAP = 9001 -- 1000 by 1000 yards
map_world_sizes[MAP] = { 1000, 1000 }

-- The case of spike 2: Steamwheedle Port, the player at 67.47, 21.11 facing 5.130, the spot at 67.7, 21.0.
local SPIKE = { mapID = 1446, x = 0.6747, y = 0.2111, facing = 5.130 }

local function Shifted(facing)
    return { mapID = SPIKE.mapID, x = SPIKE.x, y = SPIKE.y, facing = facing }
end

test("the spike's cast finds the spot of Steamwheedle Port", function()
    local spot = assert(P.Geometry(SPIKE), "a spot")
    near(spot.x, 0.677)
    near(spot.y, 0.210)
    same(Pools.KindIDs(spot.mask), { 180712, 180750, 180751, 180752 })
end)

-- Another spot of the port may lie ahead then; the spike's spot must not.
local function FindsSpikeSpot(spot)
    return spot ~= nil and math.abs(spot.x - 0.677) < 1e-6 and math.abs(spot.y - 0.210) < 1e-6
end

-- The limit at 16.7 yards is about 42 degrees, and the spike faced the spot 6 degrees off.
test("the spot 55 degrees off the facing is not ahead", function()
    eq(FindsSpikeSpot(P.Geometry(Shifted(SPIKE.facing + math.rad(55)))), false, "left")
    eq(FindsSpikeSpot(P.Geometry(Shifted(SPIKE.facing - math.rad(55)))), false, "right")
    eq(FindsSpikeSpot(P.Geometry(Shifted(SPIKE.facing + math.rad(30)))), true, "30 degrees: within the slack")
end)

test("the bearing follows the map: north is -y, the facing turns counterclockwise", function()
    with({ { ns.GameData.PoolSpots, MAP, { 500, 485, 1, 485, 500, 2, 500, 515, 4, 515, 500, 8 } } }, function()
        P.Changed()
        local start = { mapID = MAP, x = 0.5, y = 0.5 }
        start.facing = 0
        eq(P.Geometry(start).mask, 1, "north")
        start.facing = math.pi / 2
        eq(P.Geometry(start).mask, 2, "west")
        start.facing = math.pi
        eq(P.Geometry(start).mask, 4, "south")
        start.facing = 3 * math.pi / 2
        eq(P.Geometry(start).mask, 8, "east")
    end)
    P.Changed()
end)

test("a spot 30 yards away or 4 yards away is out of reach", function()
    with({ { ns.GameData.PoolSpots, MAP, { 500, 470, 1, 500, 496, 2 } } }, function()
        P.Changed()
        eq(P.Geometry({ mapID = MAP, x = 0.5, y = 0.5, facing = 0 }), nil)
    end)
    P.Changed()
end)

test("of several spots ahead the one nearest 15 yards is the spot", function()
    with({ { ns.GameData.PoolSpots, MAP, { 500, 475, 1, 501, 486, 2 } } }, function()
        P.Changed()
        eq(P.Geometry({ mapID = MAP, x = 0.5, y = 0.5, facing = 0 }).mask, 2)
    end)
    P.Changed()
end)

test("confirmedOnly: a faint spot is skipped, a confirmed one farther ahead found (the review of 2026-12-18)",
    function()
    -- Two bundled spots north: 15 yards (kind 2) and 25 yards (kind 1); an own point confirms the farther one.
    with({ { ns.GameData.PoolSpots, MAP, { 500, 485, 2, 500, 475, 1 } } }, function()
        ns.db.pools.points[MAP] = nil
        P.Changed()
        local start = { mapID = MAP, x = 0.5, y = 0.5, facing = 0 }
        eq(P.Geometry(start).mask, 2, "every spot: the one nearest 15 yards")
        eq(P.Geometry(start, nil, true), nil, "both faint")
        ns.db.pools.points[MAP] = { { x = 0.5, y = 0.475, mask = 1, n = 1, known = true } }
        P.Changed()
        eq(P.Geometry(start).mask, 2, "every spot: still the nearer faint one")
        eq(P.Geometry(start, nil, true).mask, 1, "confirmed only: the farther confirmed one")
        ns.db.pools.points[MAP] = nil
    end)
    P.Changed()
end)

test("no map position, no map size or no facing gives no geometry", function()
    eq(P.Geometry({ mapID = 1446, facing = 5.130 }), nil, "no position")
    eq(P.Geometry({ mapID = 9002, x = 0.5, y = 0.5, facing = 0 }), nil, "no size")
    eq(P.Geometry({ mapID = 1446, x = SPIKE.x, y = SPIKE.y }), nil, "no facing")
end)

test("a secret facing is no facing", function()
    player_facing = 5.130
    secret_values[5.130] = true
    eq(P.Facing(), nil)
    secret_values[5.130] = nil
    eq(P.Facing(), 5.130)
    player_facing = nil
end)
