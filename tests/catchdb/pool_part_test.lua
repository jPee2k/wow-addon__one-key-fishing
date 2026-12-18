-- CatchDB.lua: a pool cast (Pools/Judge.lua) is written into its place's pool part p of both tables (spec 040,
-- data-model.md, research R16): c and i, or m and u, inclusive in the cell's totals. The tests share one login.

local OILY_FISH, OTHER, BLOATED = 6358, 6303, 6643
local RACK = 1280341

player_map_id = 1446 -- Tanaris, here 1000 by 1000 yards, no spots: the hover decides
map_world_sizes[1446] = { 1000, 1000 }
player_map_position = { 0.55, 0.55 }
player_facing = 1
fishing_rank = 300
load_addon()

local CatchDB = ns.CatchDB
local P = ns.Pools.private
local KEY = "1446:4:55"
ns.GameData.PoolSpots[1446] = {}
P.MarkPoint = function() end -- no own spots: an open cast stays open
P.Changed()

local function mine()
    return ns.db.shared.mine[KEY]
end

local function own()
    local shared = ns.db.shared
    return shared.records[shared.myID].builds["1.60.1"][KEY]
end

local function Hover()
    world_cursor = { type = 4, lines = { { leftText = "Oily Blackmouth School" } } }
    P.Read()
    world_cursor = nil
end

local function Open()
    P.ClearHover()
    advance(60) -- the sticky pool runs out
end

enter_fishing_mode()

test("an open cast writes no pool part, and there is no pool data yet", function()
    Open()
    fish_cast({ { OTHER, 1 } })
    eq(mine().p, nil)
    eq(own().p, nil)
    eq(CatchDB.HasPoolData(), false)
end)

test("a pool catch adds c and i to the pool part of both tables; HasPoolData turns true", function()
    Open()
    Hover()
    fish_cast({ { OILY_FISH, 2 } })
    for name, cell in pairs({ mine = mine(), record = own() }) do
        eq(cell.c, 2, name .. " totals")
        eq(cell.p.c, 1, name .. " pool catches")
        eq(cell.p.m, 0, name .. " pool misses written")
        eq(cell.p.i[OILY_FISH][1], 1, name .. " pool item catches")
        eq(cell.p.i[OILY_FISH][2], 2, name .. " pool item pieces")
    end
    eq(CatchDB.HasPoolData(), true, "the cached no was dropped")
end)

test("a pool miss adds m, a cut pool cast also u", function()
    Open()
    Hover()
    fish_cast()
    Hover()
    cut_cast()
    for name, cell in pairs({ mine = mine(), record = own() }) do
        eq(cell.p.m, 2, name .. " pool misses")
        eq(cell.p.u, 1, name .. " pool cut casts")
        eq(cell.u, 1, name .. " the cell's cut casts")
        assert(cell.m >= cell.p.m, name .. " inclusive")
    end
end)

test("a cast in a camp bonus and a pool is in both q and p", function()
    Open()
    auras = { [RACK] = { expirationTime = GetTime() + 3000, duration = 3600 } }
    fire("UNIT_AURA", "player")
    Hover()
    fish_cast({ { OILY_FISH, 1 }, { BLOATED, 1 } })
    for name, cell in pairs({ mine = mine(), record = own() }) do
        eq(cell.q["1"].c, 1, name .. " bonus part")
        eq(cell.p.c, 2, name .. " pool part")
    end
    auras = {}
    fire("UNIT_AURA", "player")
end)

test("the own record with its pool part passes the record check", function()
    local shared = ns.db.shared
    local ok, reason = CatchDB.CheckRecord(shared.records[shared.myID])
    eq(ok, true, reason)
end)

test("an own part of an older build (no m) stays one: its catches grow, no miss is added", function()
    mine().p.m, mine().p.u = nil, nil
    Open()
    Hover()
    fish_cast()
    eq(mine().p.m, nil, "a miss leaves it without m")
    local catches = mine().p.c
    Hover()
    fish_cast({ { OILY_FISH, 1 } })
    eq(mine().p.m, nil, "a catch too")
    eq(mine().p.c, catches + 1, "the catch counts")
end)

test("a part with misses only counts as pool data", function()
    local cells = { ["1446:4:11"] = { c = 0, m = 3, t = 30, i = {}, p = { c = 0, m = 2, i = {} } } }
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = cells }
    ns.db.shared.mine, ns.CatchDB.private.poolData = {}, nil
    ns.db.shared.records[ns.db.shared.myID].builds["1.60.1"] = {}
    ns.Fire("SHARED_DATA_CHANGED")
    eq(CatchDB.HasPoolData(), true)
end)

---------------------------------------------------------------------------
-- The own record's pool knowledge k (spec 040, research R12)
---------------------------------------------------------------------------
local function record()
    local shared = ns.db.shared
    return shared.records[shared.myID]
end

test("an empty knowledge writes no k", function()
    Open()
    fish_cast({ { OTHER, 1 } })
    eq(record().k, nil)
end)

test("a settled cast after the stamp moved writes k, within the record's limits", function()
    local names = {}
    for i = 1, 40 do
        names["pool " .. i] = { name = "Pool " .. i, ids = { 180656 }, v = 2, learned = true, last = i }
    end
    ns.db.pools.names.enUS = names
    ns.db.pools.points[1446] = {}
    for i = 1, 250 do
        table.insert(ns.db.pools.points[1446], { x = i / 1000, y = 0.5, mask = 2 ^ 5, n = 2 })
    end
    P.Changed()
    Open()
    fish_cast({ { OTHER, 1 } })
    local k = record().k
    eq(#k.n, 32, "32 names")
    eq(k.n[1].t, "Pool 40", "the newest first")
    eq(#k.s, 200, "200 points")
    -- The knowledge alone: the test before emptied the record's cells under its seq.
    local ok, reason = CatchDB.private.CheckKnowledge(k)
    eq(ok, true, reason)
    same(ns.Share.Store.ForSending(record()).k, k, "and is sent")
end)

test("without a change of the stamp k is not written again; a change that empties it removes it", function()
    record().k.n[1].v = 9
    fish_cast({ { OTHER, 1 } })
    eq(record().k.n[1].v, 9, "not rewritten")
    ns.db.pools.names, ns.db.pools.points = {}, {}
    P.Changed()
    fish_cast({ { OTHER, 1 } })
    eq(record().k, nil)
end)
