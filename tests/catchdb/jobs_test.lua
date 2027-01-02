-- CatchDB/CatchDB.lua and CatchDB/Pools.lua as jobs of the shared frame limit (specs/044-performance,
-- contracts/background-work.md): the walk over the area names ("areas") and the build of the other players' pool
-- knowledge ("pool knowledge"): the answers of 1.12.0, no timer of their own, an error that leaves nothing waiting.

local FISH = 6291
OneKeyFishingDB = { shareNotice = true, shareNoticeChannel = true, settings = { shareDB = true } }
player_map_id, player_map_position = 1421, { 0.5, 0.5 }
map_world_sizes[1421] = { 1000, 1000 }
area_names = { [5] = "Crystal Lake", [95] = "Far Lake" }
load_addon(function()
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = {},
        pools = { names = { enUS = { { "Seed Pool", 180656 } } }, spots = { [1421] = { 100, 100, 2 ^ 5 } } } }
end)
advance(0)

local CatchDB, P = ns.CatchDB, ns.CatchDB.private
local shared = ns.db.shared
P.MAX_AREA_ID, P.AREA_CHUNK = 100, 10

-- The names of the jobs started, and the C_Timer.After(0) calls made, while fn runs.
local function Watch(fn)
    local started, defers = {}, 0
    local run, after = ns.Work.Run, C_Timer.After
    ns.Work.Run = function(name, step)
        table.insert(started, name)
        C_Timer.After = after -- the driver's own timer
        run(name, step)
        C_Timer.After = function(delay, callback)
            defers = defers + (delay == 0 and 1 or 0)
            after(delay, callback)
        end
    end
    C_Timer.After = function(delay, callback)
        defers = defers + (delay == 0 and 1 or 0)
        after(delay, callback)
    end
    fn()
    ns.Work.Run, C_Timer.After = run, after
    return started, defers
end

local function Lookup(subzone)
    sub_zone = subzone
    local answers = {}
    CatchDB.LookupArea(function(areaID) table.insert(answers, areaID) end)
    return answers
end

test("a subzone among the first IDs is answered inside the call, without a job", function()
    local answers
    local started, defers = Watch(function() answers = Lookup("Crystal Lake") end)
    eq(answers[1], 5)
    eq(#started, 0)
    eq(defers, 0)
end)

test("a subzone further on is found by the job areas", function()
    local answers
    local started, defers = Watch(function() answers = Lookup("Far Lake") end)
    eq(table.concat(started, ","), "areas")
    eq(defers, 0, "no timer of its own")
    eq(#answers, 0)
    advance(0)
    eq(answers[1], 95)
    eq(#answers, 1)
    eq(ns.Work.Numbers("areas").chunks, 9, "the first ten IDs were read in the call")
end)

test("an error in a chunk of the walk: the next lookup starts a new one and is answered", function()
    P.ResetAreas()
    local getAreaInfo = C_Map.GetAreaInfo
    local answers = Lookup("Far Lake")
    C_Map.GetAreaInfo = function() error("not foreseen") end
    run_frame()
    C_Map.GetAreaInfo = getAreaInfo
    eq(#take_errors(), 1)
    eq(ns.Work.IsActive("areas"), false)
    local again = Lookup("Far Lake")
    eq(ns.Work.IsActive("areas"), true)
    advance(0)
    eq(#answers, 0, "the lost walk answers nobody")
    eq(again[1], 95)
end)

-- `count` players who report the same name.
local function Report(count)
    for i = 1, count do
        local id = ns.Base32(9000 + i, 8)
        shared.records[id .. "@0"] = { id = id, epoch = 0, seq = 2, seen = 1, proof = ("a"):rep(16),
            k = { n = { { l = "enUS", t = "Odd School", i = { 180663, 180656 }, v = 2 } },
                s = { { m = 1421, x = 5000, y = 5000, i = { 180656 }, v = 2 } } },
            builds = { ["1.60.1"] = { ["1421:3:55"] = catch_cell(4, 1, { [FISH] = { 4, 4 } }) } } }
    end
end

-- Pools.SetShared's arguments of the builds fn starts and finishes.
local function Shared(fn)
    local got = {}
    with({ { ns.Pools, "SetShared", function(names, spots) table.insert(got, { names = names, spots = spots }) end } },
        fn)
    return got
end

test("the pool knowledge is built by its job, 10 records a chunk, with the tables of 1.12.0", function()
    Report(120)
    local chunks = ns.Work.Numbers("pool knowledge").chunks
    local got = Shared(function()
        local started, defers = Watch(CatchDB.RebuildPoolKnowledge)
        eq(table.concat(started, ","), "pool knowledge")
        eq(defers, 0, "no timer of its own")
        advance(0)
    end)
    eq(ns.Work.Numbers("pool knowledge").chunks - chunks, 12)
    eq(#got, 1)
    same(got[1].names, { enUS = { ["seed pool"] = { 180656 }, ["odd school"] = { 180656, 180663 } } })
    same(got[1].spots, { [1421] = { 100, 100, 2 ^ 5, 500, 500, ns.Pools.MaskOf({ 180656 }) } })
end)

test("a build asked for in the middle of another replaces it", function()
    local got = Shared(function()
        CatchDB.RebuildPoolKnowledge()
        run_frame()
        for key in pairs(shared.records) do
            if key ~= shared.myID then
                shared.records[key] = nil
            end
        end
        CatchDB.RebuildPoolKnowledge()
        advance(0)
    end)
    eq(#got, 1, "one answer")
    same(got[1].names, { enUS = { ["seed pool"] = { 180656 } } }, "the newer one's")
end)

test("an error in a chunk leaves the shared tables; the next build fills them", function()
    Report(3)
    local damaged = ns.Base32(9001, 8) .. "@0"
    shared.records[damaged].k.n[1].i = nil
    local got = Shared(function()
        CatchDB.RebuildPoolKnowledge()
        advance(0)
        eq(#take_errors(), 1)
        eq(ns.Work.IsActive("pool knowledge"), false)
    end)
    eq(#got, 0, "the old tables stand")
    shared.records[damaged].k.n[1].i = { 180656, 180663 }
    got = Shared(function()
        CatchDB.RebuildPoolKnowledge()
        advance(0)
    end)
    same(got[1].names.enUS["odd school"], { 180656, 180663 })
end)
