-- CatchDB/Pools.lua (spec 040, research R13): three distinct players reporting a name or a spot make
-- Pools.SetShared carry it, two do not; a bundled name of the same locale for other IDs wins; a reported point at a
-- bundled spot adds its kinds; the seed's pools table is always carried and its blocklist leaves entries out; sharing
-- off carries the seed and the imported records only.

local FISH = 6291
OneKeyFishingDB = { shareNotice = true, settings = { shareDB = true } }
player_map_id = 1421
map_world_sizes[1421] = { 1000, 1000 }
player_map_position = { 0.5, 0.5 }
fishing_rank = 230
load_addon(function()
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = {}, pools = {
        names = { enUS = { { "Seed Pool", 180656 } } },
        spots = { [1421] = { 100, 100, 2 ^ 5 } },
        blocked = { names = { enUS = { "Blocked Pool" } }, spots = { [1421] = { 900, 900 } } },
    } }
end)
advance(0) -- the login's build is a job

local Pools, P = ns.Pools, ns.Pools.private
local Store = ns.Share.Store
local shared = ns.db.shared
local ids = { "aaaaaaaa", "baaaaaab", "caaaaaac", "daaaaaad" }

local function rec(id, k)
    return prove({ id = id, epoch = 0, seq = 2, k = k,
        builds = { ["1.60.1"] = { ["1421:3:55"] = catch_cell(4, 1, { [FISH] = { 4, 4 } }) } } })
end

local function report(count, k)
    for i = 1, count do
        local result = Store.Accept(shared, rec(ids[i], k))
        assert(result == "new" or result == "same", result) -- "same": held from an earlier report of the test
    end
    advance(2.1) -- the rebuild waits REBUILD_DELAY after the last change
end

local function drop()
    local keys = {}
    for key in pairs(shared.records) do
        if key ~= shared.myID then
            shared.records[key] = nil
            table.insert(keys, key)
        end
    end
    shared.imported = {}
    ns.Fire("SHARED_DATA_CHANGED", keys, shared)
    advance(2.1) -- the rebuild waits REBUILD_DELAY after the last change
end

local function name(text, idList)
    return { n = { { l = "enUS", t = text, i = idList, v = 2 } }, s = {} }
end

local function point(x, y, idList)
    return { n = {}, s = { { m = 1421, x = x, y = y, i = idList, v = 2 } } }
end

test("the seed's pools are carried and its blocklist applies", function()
    same(P.LookupName("Seed Pool"), { 180656 })
    local spot = Pools.NearestSpot(1421, 0.1, 0.1)
    assert(spot and spot.sources.shared and spot.confirmed, "the seed's spot")
    eq(P.LookupName("Blocked Pool"), nil)
    ns.GameData.PoolSpots[1421] = { 900, 900, 2 ^ 5 }
    P.Changed()
    local _, yards = Pools.NearestSpot(1421, 0.9, 0.9)
    assert(not yards or yards > 8, "the blocked bundled spot is hidden")
    ns.GameData.PoolSpots[1421] = nil
    P.Changed()
end)

test("two players' name is not used, three players' is", function()
    report(2, name("Odd School", { 180663, 180656 }))
    eq(P.LookupName("Odd School"), nil, "two")
    report(3, name("Odd School", { 180663, 180656 }))
    local found, source = P.LookupName("odd school")
    same(found, { 180656, 180663 })
    eq(source, "shared")
    drop()
    eq(P.LookupName("Odd School"), nil, "gone with the records")
end)

test("a bundled name of the locale for other IDs wins; the blocklist leaves a name out", function()
    report(3, name("Sagefish School", { 180750 }))
    same(P.LookupName("Sagefish School"), { 180656, 180663 }, "the bundled IDs")
    drop()
    report(3, name("Blocked Pool", { 180656 }))
    eq(P.LookupName("Blocked Pool"), nil)
    drop()
end)

test("three players' spot is used, two players' not; at a bundled spot it adds its kinds", function()
    report(2, point(5000, 5000, { 180656 }))
    local _, yards = Pools.NearestSpot(1421, 0.5, 0.5)
    assert(not yards or yards > 8, "two")
    drop()
    report(3, point(5000, 5030, { 180656 }))
    local spot, near = Pools.NearestSpot(1421, 0.5, 0.5)
    assert(near and near <= 8 and spot.confirmed, "three")
    drop()
    ns.GameData.PoolSpots[1421] = { 300, 300, 2 ^ 17 }
    P.Changed()
    report(3, point(3000, 3000, { 180656 }))
    spot = Pools.NearestSpot(1421, 0.3, 0.3)
    same(Pools.KindIDs(spot.mask), { 180656, 180750 }, "the kinds joined")
    eq(spot.confirmed, true)
    drop()
    ns.GameData.PoolSpots[1421] = nil
    P.Changed()
end)

test("sharing off: only the imported records count", function()
    report(3, name("Odd School", { 180656 }))
    ns.Share.SetEnabled(false)
    advance(2.1) -- the rebuild waits REBUILD_DELAY after the last change
    eq(P.LookupName("Odd School"), nil, "not imported")
    same(P.LookupName("Seed Pool"), { 180656 }, "the seed still")
    ns.Share.SetEnabled(true)
    advance(2.1) -- the rebuild waits REBUILD_DELAY after the last change
    same(P.LookupName("Odd School"), { 180656 }, "back with sharing on")
end)

test("a burst of changes rebuilds once, after the changes stop, not in the frame of each change", function()
    local calls = 0
    with({ { ns.Pools, "SetShared", function() calls = calls + 1 end } }, function()
        for _ = 1, 5 do
            ns.Fire("SHARED_DATA_CHANGED", nil, shared)
            advance(0.5)
        end
        eq(calls, 0, "none while the changes go on")
        advance(2.1)
        eq(calls, 1, "one after them")
    end)
end)
