-- CatchDB.lua: the water filter and HasPoolData (specs/005-catch-catalog, research R5, data-model.md "Views"). The
-- tests run in order and share one login.

local FISH, OIL = 6291, 6358

player_map_id = 1415
player_map_position = { 0.43, 0.78 }
fishing_rank = 230
load_addon(function()
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = {} }
end)

local CatchDB = ns.CatchDB
local function filter(water, range)
    return { range = range or "all", source = "all", water = water }
end

test("without any pool part there is no pool data", function()
    fish_cast({ { FISH, 1 } })
    eq(CatchDB.HasPoolData(), false, "no pool")
    ns.Fire("SHARED_DATA_CHANGED", { "nothing@0" }, ns.db.shared)
    eq(CatchDB.HasPoolData(), false, "read again: still none")
end)

test("a seed cell with a pool part is pool data", function()
    local pooled = catch_cell(60, 10, { [FISH] = { 40, 40 }, [OIL] = { 20, 25 } })
    pooled.k, pooled.p = 2, { c = 25, i = { [FISH] = { 10, 10 }, [OIL] = { 15, 20 } } }
    local weighted = catch_cell(20, 0, { [FISH] = { 20, 20 } })
    weighted.k, weighted.r, weighted.x, weighted.p = 3, 60, 18, { c = 5, i = { [FISH] = { 5, 5 } } }
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = { ["1415:3:47"] = pooled,
        ["1415:3:11"] = weighted, ["1415:3:22"] = catch_cell(30, 5, { [FISH] = { 30, 30 } }) } }
    ns.Fire("SHARED_DATA_CHANGED")
    eq(CatchDB.HasPoolData(), true, "the seed has a pool")
end)

test("pool and open water add up to everywhere: catches, items, players (SC-007)", function()
    for _, view in ipairs({ { CatchDB.QueryMap(1415, filter("all")), CatchDB.QueryMap(1415, filter("pool")),
        CatchDB.QueryMap(1415, filter("open")) } }) do
        local all, pool, open = view[1], view[2], view[3]
        eq(pool.catches + open.catches, all.catches - 40, "catches (the weighted cell's raw 60 count as 20 + 40)")
        local function itemCatches(v, itemID)
            for _, item in ipairs(v.items) do
                if item.itemID == itemID then
                    return item.catches
                end
            end
            return 0
        end
        eq(itemCatches(pool, OIL) + itemCatches(open, OIL), itemCatches(all, OIL), "oil")
        eq(itemCatches(pool, FISH) + itemCatches(open, FISH), itemCatches(all, FISH), "fish")
    end
    -- The miss rate is a place's (Query, the data's range 225-299: spec 021), never under a water filter.
    eq(CatchDB.Query(1415, "47", filter("pool", 3)).missRate, nil, "no miss rate for pools")
    eq(CatchDB.Query(1415, "47", filter("open", 3)).missRate, nil, "nor open water")
    assert(CatchDB.Query(1415, "47", filter("all", 3)).missRate, "everywhere has it")
    eq(CatchDB.QueryMap(1415, filter("all")).missRate, nil, "the catalog's map view has none (spec 021)")
end)

test("the 50-catch rule counts the filtered catches; a weighted seed cell uses its filtered c", function()
    eq(CatchDB.Query(1415, "47", filter("all", 3)).scope, "spot", "60 catches at the spot")
    eq(CatchDB.Query(1415, "47", filter("pool", 3)).scope, "map", "25 of them from a pool: too few")
    eq(CatchDB.Query(1415, "47", filter("open", 3)).scope, "map", "35 in open water: too few")
    eq(CatchDB.Query(1415, "11", filter("all", 3)).scope, "spot", "the weighted cell's 60 raw catches")
    eq(CatchDB.Query(1415, "11", filter("pool", 3)).scope, "map", "its filtered c: 5")
    eq(CatchDB.QueryMap(1415, filter("pool")).players, 3, "players of the parts with filtered catches")
end)

test("every view takes the filter, and Query's cache tells the waters apart", function()
    local all = CatchDB.Query(1415, "11", filter("all", 3))
    local pool = CatchDB.Query(1415, "11", filter("pool", 3))
    assert(all ~= pool, "two cache entries")
    local cells = CatchDB.QueryCells(1415, filter("pool"))
    eq(#cells, 2, "only the cells with pool catches")
    for _, view in ipairs(cells) do
        assert(view.cell == "47" or view.cell == "11", view.cell)
    end
    eq(CatchDB.QueryMap(1415, filter("pool")).catches, 30, "25 + 5")
end)

-- Spec 040 (research R17): a pool part with misses splits them; a part of an older build (no m) leaves the miss rate
-- unknown under a water filter.
test("pool parts with misses: Pools has p.m, Open water the rest, each with a miss rate", function()
    local pooled = catch_cell(60, 12, { [FISH] = { 40, 40 }, [OIL] = { 20, 25 } })
    pooled.k, pooled.u = 2, 4
    pooled.p = { c = 25, m = 5, u = 1, i = { [FISH] = { 10, 10 }, [OIL] = { 15, 20 } } }
    ns.SeedData = { epoch = 2, absorbed = {}, resets = {}, cells = { ["1415:3:47"] = pooled } }
    ns.Fire("SHARED_DATA_CHANGED")
    local pool = CatchDB.Query(1415, "47", filter("pool", 3))
    local open = CatchDB.Query(1415, "47", filter("open", 3))
    local all = CatchDB.Query(1415, "47", filter("all", 3))
    eq(pool.misses, 4, "the pool's honest misses: 5 - 1")
    eq(open.misses, 4, "open water's: 7 - 3")
    eq(all.misses, 8)
    near(pool.missRate, 4 / (25 + 4), "the pool's miss rate")
    near(open.missRate, 4 / (36 + 4), "open water's (and the first test's own catch on the map)")
    eq(pool.missLittleData, true, "29 casts: little data by the filtered counts")
end)

test("a scope with a part of an older build gives no miss rate under a water filter", function()
    -- 60 pool and 60 open catches in each: the spot is the scope under both filters.
    local new = catch_cell(120, 12, { [FISH] = { 120, 120 } })
    new.k, new.p = 2, { c = 60, m = 5, i = { [FISH] = { 60, 60 } } }
    local old = catch_cell(120, 12, { [FISH] = { 120, 120 } })
    old.k, old.p = 2, { c = 60, i = { [FISH] = { 60, 60 } } }
    ns.SeedData = { epoch = 3, absorbed = {}, resets = {}, cells = { ["1415:3:47"] = new, ["1415:3:48"] = old } }
    ns.Fire("SHARED_DATA_CHANGED")
    assert(CatchDB.Query(1415, "47", filter("pool", 3)).missRate, "the new part alone")
    eq(CatchDB.Query(1415, "48", filter("pool", 3)).missRate, nil, "the old part")
    eq(CatchDB.Query(1415, "48", filter("open", 3)).missRate, nil, "nor its open water")
    assert(CatchDB.Query(1415, "48", filter("all", 3)).missRate, "everywhere has it")
end)
