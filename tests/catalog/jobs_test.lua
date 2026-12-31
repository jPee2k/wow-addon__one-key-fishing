-- Catalog.lua and BestPlaces.lua as jobs of the shared frame limit (specs/044-performance,
-- contracts/background-work.md): the default index is the job "catalog", another filter's "catalog 2", every ranking
-- "best places" over a queue; an error in a chunk leaves nothing waiting. The tests share one login, in order.

local FISH, GEM = 6291, 6355
item_names[FISH], item_names[GEM] = "Deviate Fish", "Gem"
item_prices[FISH], item_prices[GEM] = 10, 100

player_map_id, player_map_position, fishing_rank = 3001, { 0.43, 0.78 }, 230
player_level = 60

local function Seed(count)
    local cells = {}
    for n = 1, count do
        cells[(3000 + n) .. ":" .. n % 4 .. ":55"] = { c = 60 + n, m = 10, t = 700, k = 1,
            i = { [FISH] = { 60, 60 }, [GEM] = n > 1 and { n, n } or nil } }
    end
    return { epoch = 1, absorbed = {}, resets = {}, cells = cells }
end

load_addon(function() ns.SeedData = Seed(12) end)

local Catalog, BestPlaces, CatchDB = ns.Catalog, ns.BestPlaces, ns.CatchDB
local ALL = Catalog.DefaultFilter()
BestPlaces.SetSafe(false)

local function Filter(range, bonus)
    return { range = range, source = "all", water = "all", bonus = bonus or "all" }
end

local function Active()
    local list = {}
    for _, name in ipairs({ "catalog", "catalog 2", "best places" }) do
        if ns.Work.IsActive(name) then
            table.insert(list, name)
        end
    end
    return table.concat(list, ",")
end

local function Items(filter)
    local list, state = Catalog.Items(filter)
    local out = {}
    for _, row in ipairs(list) do
        table.insert(out, ("%d:%d:%.3f"):format(row.itemID, row.zones, row.chance))
    end
    return table.concat(out, " "), state
end

local function Zones(filter)
    local list, state = BestPlaces.Zones(filter)
    local out = {}
    for _, zone in ipairs(list) do
        table.insert(out, ("%d:%.0f"):format(zone.mapID, zone.goldPerHour))
    end
    return table.concat(out, " "), state
end

-- Runs fn with CatchDB.QueryMap raising an error for `mapID`.
local function Failing(mapID, fn)
    local queryMap = CatchDB.QueryMap
    with({ { CatchDB, "QueryMap", function(id, ...)
        if id == mapID then
            error("not foreseen")
        end
        return queryMap(id, ...)
    end } }, fn)
end

test("the default index is the job catalog, another filter's catalog 2; a third filter takes the second's", function()
    eq(select(2, Items(ALL)), "building")
    eq(Active(), "catalog")
    eq(select(2, Items(Filter(1))), "building")
    eq(Active(), "catalog,catalog 2")
    run_frame()
    eq(select(2, Items(Filter(2))), "building", "the index of range 1 is dropped with its walk")
    advance(0)
    eq(Active(), "")
    eq(Items(ALL), "6291:12:0.984 6355:11:0.167", "as in 1.12.0")
    eq(Items(Filter(2)), "6291:9:0.984 6355:8:0.167", "the ranges up to 2")
    eq(ns.Work.Numbers("catalog 2").runs, 2)
end)

test("the rankings are built one after another by one job", function()
    eq(select(2, Zones(Filter("all"))), "building")
    eq(select(2, Zones(Filter(1))), "building")
    eq(Active(), "best places")
    eq(ns.Work.Numbers("best places").runs, 1, "the second joined the queue")
    for _ = 1, 12 do
        run_frame()
    end
    eq(select(2, Zones(Filter("all"))), "ready", "the first after its 12 maps")
    eq(select(2, Zones(Filter(1))), "building")
    advance(0)
    eq(Active(), "")
    eq(Zones(Filter("all")), "3012:9257 3011:8743 3010:8229 3009:7714 3008:7200 3007:6686 3006:6171 3005:5657 "
        .. "3004:5143 3003:4629")
    eq((Zones(Filter(1))), "3012:9257 3009:7714 3008:7200 3005:5657 3004:5143 3001:3086")
end)

test("a ranking dropped for newer filters leaves the queue", function()
    Zones(Filter(2, "none"))
    Zones(Filter(3, "none"))
    run_frame()
    Zones(Filter(1, "none")) -- the third: the first one's walk ends
    local chunks = ns.Work.Numbers("best places").chunks
    advance(0)
    eq(ns.Work.Numbers("best places").chunks - chunks, 24, "the maps of the two kept ones")
    eq(select(2, Zones(Filter(3, "none"))), "ready")
    eq(select(2, Zones(Filter(1, "none"))), "ready")
end)

test("an error in a first build of an index: the next request builds it though no stamp moved", function()
    Failing(3002, function()
        Items(Filter(3))
        advance(0)
        eq(#take_errors(), 1)
        eq(Active(), "")
    end)
    eq(select(2, Items(Filter(3))), "building", "not ready, and a new build runs")
    eq(Active(), "catalog 2")
    advance(0)
    eq(Items(Filter(3)), "6291:12:0.984 6355:11:0.167")
end)

test("an error in a rebuild: the old index answers, and the next request builds the rest", function()
    local before = Items(ALL)
    ns.Fire("SHARED_DATA_CHANGED") -- every stamp
    Failing(3002, function()
        eq(Items(ALL), before, "the old one")
        advance(0)
        eq(#take_errors(), 1)
    end)
    eq(Active(), "")
    eq(Items(ALL), before, "still the old one")
    eq(Active(), "catalog", "and a new build")
    advance(0)
    eq(Active(), "")
    eq(Items(ALL), before, "the same data")
    eq(Active(), "", "nothing more to do")
end)

test("an error in a ranking: the next one is still built, the failed one at its next request", function()
    ns.Fire("SETTINGS_CHANGED", "auctionPrices") -- every zone's numbers
    local a, b = Filter("all"), Filter(1)
    Zones(a)
    Zones(b)
    Failing(3012, function() -- the first map the walk takes
        run_frame()
        eq(#take_errors(), 1)
    end)
    eq(Active(), "")
    eq(select(2, Zones(b)), "building")
    eq(Active(), "best places", "the queue goes on without the failed one")
    advance(0)
    eq(select(2, Zones(b)), "ready")
    eq(Active(), "", "the failed one waits for its request")
    eq(select(2, Zones(a)), "building")
    advance(0)
    eq(select(2, Zones(a)), "ready")
end)

test("three jobs in one frame spend the limit once", function()
    ns.SeedData = Seed(60)
    ns.Fire("SHARED_DATA_CHANGED")
    local queryMap = CatchDB.QueryMap
    with({ { _G, "profile_ms", 0 }, { CatchDB, "QueryMap", function(...)
        profile_ms = profile_ms + 1
        return queryMap(...)
    end } }, function()
        Items(ALL)
        Items(Filter(1))
        Zones(Filter("all"))
        eq(Active(), "catalog,catalog 2,best places")
        local frames = 0
        while Active() ~= "" do
            local before = profile_ms
            run_frame()
            frames = frames + 1
            assert(profile_ms - before <= 4, "one limit and at most one chunk more: " .. profile_ms - before)
        end
        assert(frames >= 40, "60 + 60 + some maps, three a frame: " .. frames)
    end)
end)
