-- Pools/Judge.lua: the casts after a pool catch at the same place stay in that pool (spec 040, research R9).

player_map_id = 1446
map_world_sizes[1446] = { 1000, 1000 }
fishing_rank = 300
load_addon()

local Pools = ns.Pools
local P = Pools.private
local TRUNK, OILY_FISH, OTHER = 21228, 6358, 6303
local FACING = 1
ns.GameData.PoolSpots[1446] = {} -- no geometry: the sticky pool alone
P.MarkPoint = function() end -- nor the own points, which become spots after two catches (tests/pools/spots_test.lua)
P.Changed()

enter_fishing_mode()

local function Judged()
    return Pools.CastJudgment(ns.GetFishingCastID())
end

-- A certain pool catch at 0.5, 0.5 starts a sticky pool of 180712, 180750, 180751, 180752 (max 6 and 4).
local function Start()
    advance(60)
    player_map_position, player_facing = { 0.5, 0.5 }, FACING
    ns.db.pools.points = {}
    P.Changed()
    fish_cast({ { TRUNK, 1 } })
    eq(Judged().how, "certain")
end

test("the next casts at the place are sticky, catches and misses", function()
    Start()
    fish_cast({ { OILY_FISH, 1 } })
    eq(Judged().how, "sticky")
    same(Judged().ids, { 180712, 180750, 180751, 180752 })
    fish_cast()
    eq(Judged().how, "sticky", "a miss")
    cut_cast()
    eq(Judged().how, "sticky", "a cut cast")
end)

test("a move of more than 3 yards ends it", function()
    Start()
    player_map_position = { 0.5 + 0.0025, 0.5 }
    fish_cast({ { OILY_FISH, 1 } })
    eq(Judged().how, "sticky", "2.5 yards")
    Start()
    player_map_position = { 0.5 + 0.0035, 0.5 }
    fish_cast({ { OILY_FISH, 1 } })
    eq(Judged().how, "open", "3.5 yards")
end)

test("a turn of more than 20 degrees ends it", function()
    Start()
    player_facing = FACING + math.rad(21)
    fish_cast({ { OILY_FISH, 1 } })
    eq(Judged().how, "open")
end)

test("more than 40 seconds after the last cast ends it", function()
    Start()
    advance(37) -- fish_cast waits 2 s after the loot: the next cast starts 39 s after it
    fish_cast({ { OILY_FISH, 1 } })
    eq(Judged().how, "sticky", "39 s")
    advance(39)
    fish_cast({ { OILY_FISH, 1 } })
    eq(Judged().how, "open", "41 s")
end)

test("the kinds' largest number of catches ends it", function()
    Start()
    for i = 2, 6 do
        fish_cast({ { OILY_FISH, 1 } })
        eq(Judged().how, "sticky", "catch " .. i)
    end
    fish_cast({ { OILY_FISH, 1 } })
    eq(Judged().how, "open", "the seventh")
end)

test("a catch that does not fit is open water and ends it", function()
    Start()
    fish_cast({ { OTHER, 1 } })
    eq(Judged().how, "open")
    fish_cast({ { OILY_FISH, 1 } })
    eq(Judged().how, "open", "the sticky pool ended")
end)

test("a spot ahead whose kinds the catch does not fit leaves the sticky pool to judge it (research R8)", function()
    -- A Sagefish spot (180656, mask 32) 15 yards ahead: the geometry finds it, Oily Blackmouth does not fit it.
    local ahead = { 500 - math.sin(FACING) * 15, 500 - math.cos(FACING) * 15, 32 }
    with({ { ns.GameData.PoolSpots, 1446, ahead } }, function()
        P.Changed()
        Start()
        fish_cast({ { OILY_FISH, 1 } })
        eq(Judged().how, "sticky")
        same(Judged().ids, { 180712, 180750, 180751, 180752 })
    end)
    P.Changed()
end)

local function HoverOf(name)
    world_cursor = { type = 4, lines = { { leftText = name } } }
    P.Read()
    world_cursor = nil
end

test("a catch judged into another pool starts the count again", function()
    advance(60)
    player_map_position, player_facing = { 0.5, 0.5 }, FACING
    P.ClearHover()
    HoverOf("Sagefish School") -- 180656 (max 6), 180663 (max 8)
    fish_cast({ { 21071, 1 } })
    eq(Judged().how, "hover")
    P.ClearHover()
    for _ = 1, 5 do -- 6 catches: within Sagefish's 8, at Oily Blackmouth's 6
        fish_cast({ { 21071, 1 } })
        eq(Judged().how, "sticky")
    end
    HoverOf("Oily Blackmouth School") -- 180750 (max 6): a new pool at the same place
    fish_cast({ { OILY_FISH, 1 } })
    eq(Judged().how, "hover")
    P.ClearHover()
    fish_cast({ { OILY_FISH, 1 } })
    eq(Judged().how, "sticky", "the second catch of the new pool")
end)

test("loot the hover's kinds do not fit goes on to the sticky pool (research R8)", function()
    advance(60)
    player_map_position, player_facing = { 0.5, 0.5 }, FACING
    P.ClearHover()
    HoverOf("Sagefish School")
    fish_cast({ { 21071, 1 } })
    eq(Judged().how, "hover")
    P.ClearHover()
    fish_cast({ { 21071, 1 } })
    eq(Judged().how, "sticky")
    HoverOf("Oily Blackmouth School") -- the mouse passes over another pool's name
    fish_cast({ { 21071, 1 } })
    eq(Judged().how, "sticky", "the Sagefish pool still")
end)

test("a cast the catch database dropped is not judged by a later miss", function()
    advance(60)
    P.ClearHover()
    local last = ns.GetFishingCastID() or 0
    with({ { ns, "GetFishingCastID", function() return last + 0.5 end } }, function()
        ns.Fire("FISHING_CAST_START", 7620) -- a cast nothing ever settles
    end)
    fish_cast({ { OTHER, 1 } }) -- a later cast is caught: the database drops the earlier one
    fish_cast()
    eq(Pools.CastJudgment(last + 0.5), nil)
end)
