-- The honest miss rate (specs/032-honest-misses FR-010, FR-011, research R4): the misses minus the casts cut short,
-- out of the catches plus those misses, for the seed, the own data and another player's part alike; a cell without
-- u reads as before; the little-data threshold leaves the cut casts out; weights and pace do not change.

local FISH = 6291
OneKeyFishingDB = { shareNotice = true }

player_map_id = 1415
player_map_position = { 0.43, 0.78 }
fishing_rank = 230
load_addon(function()
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = {} }
end)

local CatchDB = ns.CatchDB
local shared = ns.db.shared

local function seed(cells)
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = cells }
    ns.Fire("SHARED_DATA_CHANGED")
end

local function cell(c, m, u, q)
    local made = catch_cell(c, m, { [FISH] = { c, c } })
    made.u, made.q = u, q
    return made
end

local function filter(water, bonus)
    return { range = 3, source = "all", water = water or "all", bonus = bonus }
end

test("a seed cell: 10 catches, 20 misses, 15 of them cut gives 5 / 15", function()
    seed({ ["1415:3:47"] = cell(10, 20, 15) })
    local view = CatchDB.Query(1415, "47", filter())
    near(view.missRate, 5 / 15, "honest misses over catches plus honest misses")
    eq(view.misses, 5, "the honest misses")
end)

test("the same cell without u gives today's 20 / 30", function()
    seed({ ["1415:3:47"] = cell(10, 20) })
    local view = CatchDB.Query(1415, "47", filter())
    near(view.missRate, 20 / 30, "as in 1.8.0")
    eq(view.misses, 20, "every miss")
end)

test("the little-data threshold counts catches plus honest misses", function()
    seed({ ["1415:3:47"] = cell(30, 40, 30) })
    local view = CatchDB.Query(1415, "47", filter())
    eq(view.missLittleData, true, "30 + 10 casts the game ended, below 50")
    seed({ ["1415:3:47"] = cell(30, 40) })
    view = CatchDB.Query(1415, "47", filter())
    eq(view.missLittleData, false, "70 casts without u")
end)

test("another player's part and the own data use u the same way", function()
    seed({ ["1415:3:47"] = cell(60, 0) })
    shared.records["b0000001@0"] = { id = "b0000001", epoch = 0, seq = 1, seen = 1, proof = ("a"):rep(16),
        builds = { ["1.60.1"] = { ["1415:3:47"] = cell(20, 40, 30) } } }
    ns.Fire("SHARED_DATA_CHANGED")
    local view = CatchDB.Query(1415, "47", filter())
    near(view.missRate, 10 / 90, "the part's 10 honest misses out of 60 + 20 + 10")
    shared.records["b0000001@0"] = nil
    ns.Fire("SHARED_DATA_CHANGED")
    fish_cast(nil) -- an own miss
    cut_cast() -- an own cut cast
    view = CatchDB.Query(1415, "47", filter())
    near(view.missRate, 1 / 61, "the own cut cast left out")
end)

test("open water without a pool part is the whole cell; a bonus filter uses the part's u", function()
    seed({ ["1415:3:47"] = cell(20, 30, 10, { ["1"] = { c = 10, m = 20, u = 10, i = { [FISH] = { 10, 10 } } } }) })
    near(CatchDB.Query(1415, "47", filter("open")).missRate, CatchDB.Query(1415, "47", filter()).missRate,
        "spec 040, research R17: the rate under a water filter")
    near(CatchDB.Query(1415, "47", filter(nil, "rack")).missRate, 10 / 20, "the Rack part: 10 honest of 20")
    -- No bonus: the seed's rest (10 catches, 10 misses, none cut) and the own data of the test before (1 miss, 1 cut
    -- cast, no bonus).
    near(CatchDB.Query(1415, "47", filter(nil, "none")).missRate, 11 / 21, "no bonus: 11 honest misses of 21")
end)

test("weights and pace are the same with and without u", function()
    seed({ ["1415:3:47"] = cell(40, 40, 30) })
    local with = CatchDB.Query(1415, "47", filter())
    seed({ ["1415:3:47"] = cell(40, 40) })
    local without = CatchDB.Query(1415, "47", filter())
    eq(with.catchesPerHour, without.catchesPerHour, "the pace")
    eq(with.seconds, without.seconds, "the time")
    eq(with.catches, without.catches, "the catches")
end)
