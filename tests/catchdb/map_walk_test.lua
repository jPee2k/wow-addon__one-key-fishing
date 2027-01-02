-- CatchDB/Views.lua (spec 044): a map's view prepared in chunks (WalkMap, StepWalk) is the view QueryMap computes at
-- once, for every filter; a walk follows the data under it. The tests share one login, in order.

local FISH, TROUT, OIL, GEM = 6291, 6303, 6304, 6355

local function ID(n)
    return "aaaaaa" .. string.char(97 + math.floor(n / 26), 97 + n % 26)
end

-- A cell with a pool part, a camp bonus part and a Luremaster part.
local function Cell(n)
    local cell = catch_cell(20 + n % 7, n % 5, { [FISH] = { 12, 13 }, [TROUT] = { 6 + n % 7, 8 }, [OIL] = { 2, 2 } })
    cell.p = { c = 5, m = 1, u = 0, i = { [FISH] = { 5, 6 } } }
    cell.q = { ["1"] = { c = 6, m = 1, i = { [FISH] = { 4, 4 }, [OIL] = { 2, 2 } } } }
    cell.l = { ["2"] = { c = 4, i = { [TROUT] = { 3, 3 }, [GEM] = { 1, 1 } } } }
    return cell
end

local function Record(n, cells)
    return { id = ID(n), epoch = 0, seq = 40, seen = n, proof = ("a"):rep(16), builds = { ["1.60.1"] = cells } }
end

player_map_id, player_map_position, fishing_rank = 1415, { 0.43, 0.78 }, 230
load_addon(function()
    local records, seed = {}, {}
    for r = 1, 40 do
        local cells = {}
        for p = 1, 5 do
            cells[("1415:%d:%02d"):format((r + p) % 4, (p * 7 + r) % 100)] = Cell(r + p)
        end
        records[ID(r) .. "@0"] = Record(r, cells)
    end
    for n = 1, 12 do
        seed[("1415:%d:%02d"):format(n % 4, 10 + n)] = Cell(n)
    end
    seed["1416:3:47"] = Cell(3)
    OneKeyFishingDB = { shareNotice = true, shareNoticeChannel = true, settings = { shareDB = true },
        shared = { myID = "mmmmmmmm", mine = {}, records = records } }
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = seed }
end)
fish_cast({ { FISH, 1 }, { TROUT, 2 } })

local CatchDB = ns.CatchDB
local ALL = { range = "all", source = "all", water = "all", bonus = "all" }

-- Steps the walk to its end; returns its chunks.
local function Steps(walk)
    local chunks = 1
    while CatchDB.StepWalk(walk) do
        chunks = chunks + 1
        assert(chunks < 200, "the walk never ends")
    end
    return chunks
end

-- The map's view without and with a walk, each computed anew.
local function Both(mapID, filter)
    ns.Fire("SHARED_DATA_CHANGED")
    local whole = CatchDB.QueryMap(mapID, filter)
    ns.Fire("SHARED_DATA_CHANGED")
    local walk = CatchDB.WalkMap(mapID, filter)
    local chunks = Steps(walk)
    eq(walk.done, true, "a finished walk")
    local view = CatchDB.QueryMap(mapID, filter, walk)
    assert(view ~= whole, "computed anew")
    return whole, view, chunks
end

local function EveryFilter(fn)
    for _, range in ipairs({ "all", 0, 2 }) do
        for _, source in ipairs({ "all", "mine" }) do
            for _, water in ipairs({ "all", "pool", "open" }) do
                for _, bonus in ipairs({ "all", "none", "rack", "hut" }) do
                    for _, talent in ipairs({ false, 2 }) do
                        fn({ range = range, source = source, water = water, bonus = bonus, talent = talent or nil })
                    end
                end
            end
        end
    end
end

test("the walked view is the whole one, for every filter", function()
    local count, longest = 0, 0
    EveryFilter(function(filter)
        local whole, view, chunks = Both(1415, filter)
        same(view, whole, CatchDB.FilterKey(filter))
        count, longest = count + 1, math.max(longest, chunks)
    end)
    eq(count, 144)
    assert(longest >= 8, "a large map is cut: " .. longest)
    local whole = Both(1415, ALL)
    eq(whole.players > 30 and #whole.items > 2, true, "the data is not empty")
end)

test("the same with sharing off", function()
    ns.Share.SetEnabled(false)
    local whole, view = Both(1415, ALL)
    same(view, whole)
    ns.Share.SetEnabled(true)
end)

test("a small map is one chunk, a map without data too", function()
    local whole, view, chunks = Both(1416, ALL)
    same(view, whole)
    eq(chunks, 1)
    whole, view, chunks = Both(9999, ALL)
    eq(view.scope, "none")
    same(view, whole)
    eq(chunks, 1)
end)

test("a catch between two chunks is in the view", function()
    ns.Fire("SHARED_DATA_CHANGED")
    local before = CatchDB.QueryMap(1415, ALL).catches
    ns.Fire("SHARED_DATA_CHANGED")
    local walk = CatchDB.WalkMap(1415, ALL)
    eq(CatchDB.StepWalk(walk), true)
    eq(CatchDB.StepWalk(walk), true)
    fish_cast({ { FISH, 1 } })
    Steps(walk)
    local view = CatchDB.QueryMap(1415, ALL, walk)
    eq(view.catches, before + 1)
    ns.Fire("SHARED_DATA_CHANGED")
    same(view, CatchDB.QueryMap(1415, ALL), "the whole view")
end)

test("a catch after the walk's end: its sum is not used", function()
    ns.Fire("SHARED_DATA_CHANGED")
    local walk = CatchDB.WalkMap(1415, ALL)
    Steps(walk)
    local before = CatchDB.QueryMap(1415, ALL, walk).catches
    fish_cast({ { FISH, 1 } })
    eq(CatchDB.QueryMap(1415, ALL, walk).catches, before + 1)
end)

test("a walk of another map or filter is not used", function()
    ns.Fire("SHARED_DATA_CHANGED")
    local walk = CatchDB.WalkMap(1415, ALL)
    Steps(walk)
    local pool = { range = "all", source = "all", water = "pool", bonus = "all" }
    local one, two = CatchDB.QueryMap(1416, ALL, walk), CatchDB.QueryMap(1415, pool, walk)
    ns.Fire("SHARED_DATA_CHANGED")
    same(one, CatchDB.QueryMap(1416, ALL))
    same(two, CatchDB.QueryMap(1415, pool))
end)

test("two walks in turn do not disturb each other", function()
    local rack = { range = 2, source = "all", water = "all", bonus = "rack" }
    ns.Fire("SHARED_DATA_CHANGED")
    local a, b = CatchDB.WalkMap(1415, ALL), CatchDB.WalkMap(1415, rack)
    local moreA, moreB = true, true
    while moreA or moreB do
        moreA = moreA and CatchDB.StepWalk(a)
        moreB = moreB and CatchDB.StepWalk(b)
    end
    local one, two = CatchDB.QueryMap(1415, ALL, a), CatchDB.QueryMap(1415, rack, b)
    ns.Fire("SHARED_DATA_CHANGED")
    same(one, CatchDB.QueryMap(1415, ALL))
    same(two, CatchDB.QueryMap(1415, rack))
end)

test("data that never stands still ends the walk, and the view is whole", function()
    local walk, chunks = CatchDB.WalkMap(1415, ALL), 1
    while CatchDB.StepWalk(walk) do
        ns.Fire("SHARED_DATA_CHANGED")
        chunks = chunks + 1
        assert(chunks < 10, "it never ends")
    end
    eq(walk.done, nil)
    local view = CatchDB.QueryMap(1415, ALL, walk)
    ns.Fire("SHARED_DATA_CHANGED")
    same(view, CatchDB.QueryMap(1415, ALL))
end)

test("a view kept already needs no walk", function()
    CatchDB.QueryMap(1415, ALL)
    local walk = CatchDB.WalkMap(1415, ALL)
    eq(CatchDB.StepWalk(walk), false)
    eq(walk.sum, nil, "nothing summed")
end)
