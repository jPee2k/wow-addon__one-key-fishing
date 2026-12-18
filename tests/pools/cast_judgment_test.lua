-- Pools/Judge.lua: each cast judged certain, hover, geometry, sticky or open (spec 040, research R6, R8).

player_map_id = 1446 -- Tanaris, here 1000 by 1000 yards with one test spot
map_world_sizes[1446] = { 1000, 1000 }
map_world_sizes[1433] = { 1000, 1000 }
player_map_position = { 0.5, 0.5 }
fishing_rank = 300
load_addon()

local Pools = ns.Pools
local P = Pools.private
local NORTH, SOUTH = 0, math.pi
local TRUNK, OILY_FISH, KELP, OTHER, QUEST = 21228, 6358, 3820, 6303, 6718
local SPOT_MASK = 2 ^ 16 + 2 ^ 17 -- 180712 and 180750
ns.GameData.PoolSpots[1446] = { 500, 485, SPOT_MASK } -- 15 yards north of the player
P.Changed()

enter_fishing_mode()

local function Judged()
    return Pools.CastJudgment(ns.GetFishingCastID())
end

local function Place(mapID, facing)
    player_map_id, player_facing = mapID, facing
    player_map_position = mapID and { 0.5, 0.5 } or nil
    P.ClearHover()
    world_cursor = nil
    ns.db.pools.points = {} -- the own points of earlier casts would become spots
    P.Changed()
    advance(60) -- the sticky pool of an earlier test runs out
end

-- An own point on the test spot: the spot is confirmed (research R10), so the geometry may judge a cast by it.
local function Confirm()
    ns.db.pools.points[1446] = { { x = 0.5, y = 0.485, mask = SPOT_MASK, n = 1, known = true } }
    P.Changed()
end

local function Hover(name)
    world_cursor = { type = 4, lines = { { leftText = name } } }
    P.Read()
    world_cursor = nil
    assert(P.Hover(), "a hover of " .. name)
end

test("a pool catch marks the spot ahead whose kinds fit the catch, not a nearer one of another kind", function()
    -- A Sagefish spot (180656, mask 32) 15 yards north, the trunk's spot 25 yards north.
    with({ { ns.GameData.PoolSpots, 1446, { 500, 485, 32, 500, 475, SPOT_MASK } } }, function()
        Place(1446, NORTH)
        fish_cast({ { TRUNK, 1 } })
        eq(Judged().how, "certain")
        local points = ns.db.pools.points[1446]
        eq(#points, 1)
        near(points[1].y, 0.475, "the trunk's spot")
        eq(points[1].mask, SPOT_MASK, "the spot's kinds that hold the trunk, not every kind of the zone")
        same(Judged().ids, { 180712, 180750 })
    end)
    P.Changed()
end)

test("a pool-only item makes the cast certain, with the zone's kinds that hold it", function()
    Place(1446, SOUTH)
    fish_cast({ { TRUNK, 1 } })
    eq(Judged().how, "certain")
    same(Judged().ids, { 180712, 180750, 180751, 180752 })
    eq(Pools.IsPoolCast(ns.GetFishingCastID()), true)
end)

test("certain whatever the hover says", function()
    Place(1446, SOUTH)
    Hover("Sagefish School")
    fish_cast({ { TRUNK, 1 } })
    eq(Judged().how, "certain")
    same(Judged().ids, { 180712, 180750, 180751, 180752 }, "a hover of no kind that holds it narrows nothing")
end)

test("a certain cast keeps only the hover's kinds that hold the item", function()
    Place(1446, SOUTH)
    Hover("Oily Blackmouth School")
    fish_cast({ { TRUNK, 1 } })
    eq(Judged().how, "certain")
    same(Judged().ids, { 180750 })
end)

test("a pool-only item on a map no kind of it lists only fits (Mount Hyjal's Essence of Water)", function()
    Place(2482, NORTH)
    fish_cast({ { 7080, 1 } })
    eq(Judged().how, "open", "no hover")
    Hover("Patch of Elemental Water")
    fish_cast({ { 7080, 1 } })
    eq(Judged().how, "hover", "it fits the hover")
end)

test("in an instance a pool-only item is certain only with a hover naming its kind", function()
    Place(nil, nil)
    fish_cast({ { 7080, 1 } })
    eq(Judged().how, "open", "no hover")
    Hover("Patch of Elemental Water")
    fish_cast({ { 7080, 1 } })
    eq(Judged().how, "certain")
    same(Judged().ids, { 180753 })
end)

test("only the base slot is read: a camp's kelp after it makes nothing certain", function()
    Place(1446, SOUTH)
    fish_cast({ { OILY_FISH, 1 }, { KELP, 1 } })
    eq(Judged().how, "open")
end)

test("a loot of quest items only is judged as a miss", function()
    Place(1446, SOUTH)
    fish_cast({ { QUEST, 1 } })
    eq(Judged().how, "open", "no hover")
    Hover("Oily Blackmouth School")
    fish_cast({ { QUEST, 1 } })
    eq(Judged().how, "hover", "a miss with a hover")
end)

test("loot fitting the hover's kinds makes a hover cast; a grey item or one outside the tables open water", function()
    Place(1446, SOUTH)
    Hover("Oily Blackmouth School")
    fish_cast({ { OILY_FISH, 1 } })
    eq(Judged().how, "hover")
    same(Judged().ids, { 180750 })
    Place(1446, SOUTH)
    Hover("Oily Blackmouth School")
    fish_cast({ { OILY_FISH, 1, 0 } })
    eq(Judged().how, "open", "grey")
    Place(1446, SOUTH)
    Hover("Oily Blackmouth School")
    fish_cast({ { OTHER, 1 } })
    eq(Judged().how, "open", "outside")
end)

test("a partial kind fits any base loot without a grey item", function()
    Place(1433, SOUTH)
    Hover("School of Whimsyfin")
    fish_cast({ { OTHER, 1 } })
    eq(Judged().how, "hover")
    Place(1433, SOUTH)
    Hover("School of Whimsyfin")
    fish_cast({ { OTHER, 1, 0 } })
    eq(Judged().how, "open", "grey")
end)

test("loot fitting the confirmed spot ahead makes a geometry cast", function()
    Place(1446, NORTH)
    Confirm()
    fish_cast({ { OILY_FISH, 1 } })
    eq(Judged().how, "geometry")
    same(Judged().ids, { 180712, 180750 })
    Place(1446, NORTH)
    Confirm()
    fish_cast({ { OTHER, 1 } })
    eq(Judged().how, "open", "an item outside the tables")
end)

test("loot the hover's kinds do not fit goes on to the spots ahead (research R8)", function()
    Place(1446, NORTH)
    Confirm()
    Hover("Oily Blackmouth School")
    fish_cast({ { 13422, 1 } }) -- a Stonescale Eel: the spot ahead (180712), not the Oily Blackmouth hover
    eq(Judged().how, "geometry")
    same(Judged().ids, { 180712, 180750 })
end)

test("a faint spot ahead never judges a cast: open water, no own point (the review of 2026-12-18)", function()
    Place(1446, NORTH)
    fish_cast({ { OILY_FISH, 1 } }) -- fits the faint bundled spot 15 yards north
    eq(Judged().how, "open", "the bundled spot alone proves no pool")
    eq(ns.db.pools.points[1446], nil, "the faint spot is not marked, so not confirmed")
    eq(Pools.Spots(1446)[1].confirmed, false, "still faint")
end)

test("of the spots ahead the geometry takes the confirmed one, its mark on it", function()
    -- Two spots of the test kinds north: 15 yards (nearest to 15, faint) and 25 yards (confirmed).
    with({ { ns.GameData.PoolSpots, 1446, { 500, 485, SPOT_MASK, 500, 475, SPOT_MASK } } }, function()
        Place(1446, NORTH)
        ns.db.pools.points[1446] = { { x = 0.5, y = 0.475, mask = SPOT_MASK, n = 1, known = true } }
        P.Changed()
        fish_cast({ { OILY_FISH, 1 } })
        eq(Judged().how, "geometry")
        local points = ns.db.pools.points[1446]
        eq(#points, 1, "no point on the faint spot")
        near(points[1].y, 0.475, "the confirmed spot")
        eq(points[1].n, 2, "its count")
    end)
    P.Changed()
end)

test("a certain cast still marks a faint spot ahead and so confirms it (research R11)", function()
    Place(1446, NORTH)
    eq(Pools.Spots(1446)[1].confirmed, false, "faint before")
    fish_cast({ { TRUNK, 1 } })
    eq(Judged().how, "certain")
    local points = ns.db.pools.points[1446]
    eq(#points, 1)
    near(points[1].y, 0.485, "on the faint spot, not a 15-yard estimate")
    eq(Pools.Spots(1446)[1].confirmed, true, "confirmed by the own catch")
end)

test("a miss counts for a valid hover, not for the geometry alone; a cut cast is a miss", function()
    Place(1446, SOUTH)
    Hover("Oily Blackmouth School")
    fish_cast()
    eq(Judged().how, "hover", "miss")
    Place(1446, SOUTH)
    Hover("Oily Blackmouth School")
    cut_cast()
    eq(Judged().how, "hover", "cut")
    Place(1446, NORTH)
    fish_cast()
    eq(Judged().how, "open", "geometry only")
end)

test("the judgments of the last 10 casts are kept", function()
    Place(1446, SOUTH)
    local first = ns.GetFishingCastID() + 1
    for _ = 1, 11 do
        fish_cast({ { OTHER, 1 } })
    end
    eq(Pools.CastJudgment(first), nil)
    eq(Pools.CastJudgment(first + 1).how, "open")
    eq(Pools.IsPoolCast(first + 1), false)
    eq(Pools.IsPoolCast(nil), false)
    eq(Pools.CastJudgment(nil), nil)
end)
