-- CatchDB/Index.lua (specs/044-performance, research R4): the index of the other players' records is built by the job
-- "others index" after the login; a reader that comes earlier gets it whole; an error, a change or a dropped index in
-- the middle of the build never leaves numbers missing. The expected numbers are those of 1.12.0, which built the
-- index at the first query.

local FISH, OTHER = 6291, 6303
local JOB = "others index"
local ALL = { range = "all", source = "all" }

local finished = 0 -- the reader's calls of ns.Work.Finish(JOB)

local function ID(n)
    return "aaaaaa" .. string.char(97 + math.floor(n / 26), 97 + n % 26)
end

-- `count` records of `places` cells each, over three maps.
local function Records(count, places)
    local records = {}
    for r = 1, count do
        local cells = {}
        for p = 1, places do
            local key = ("%d:%d:%02d"):format(1415 + (p * r) % 3, 2 + r % 2, (p * 7 + r) % 100)
            cells[key] = catch_cell(4 + (p + r) % 3, r % 2, { [FISH] = { 3, 3 }, [OTHER] = { 1 + r % 3, 4 } })
        end
        records[ID(r) .. "@0"] = { id = ID(r), epoch = 0, seq = 40, seen = r, proof = ("a"):rep(16),
            builds = { ["1.60.1"] = cells } }
    end
    return records
end

-- A login with these records and settings; the timers of the login wait.
local function Login(records, settings, imported)
    forget_addon()
    finished = 0
    OneKeyFishingCharDB = {}
    load_addon(function()
        OneKeyFishingDB = { shareNotice = true, shareNoticeChannel = true,
            settings = settings or { shareDB = true },
            shared = { myID = "mmmmmmmm", mine = {}, records = records, imported = imported } }
        local finish = ns.Work.Finish
        ns.Work.Finish = function(name)
            if name == JOB then
                finished = finished + 1
            end
            return finish(name)
        end
    end)
end

-- Every number of the views over the three maps as one text.
local function Numbers()
    local parts = {}
    for mapID = 1415, 1417 do
        local view = ns.CatchDB.QueryMap(mapID, ALL)
        table.insert(parts, ("%d %s c%d m%d"):format(mapID, view.scope, view.catches, view.misses))
        for _, item in ipairs(view.items) do
            table.insert(parts, ("%d:%d:%.4f:%d"):format(item.itemID, item.catches, item.chance, item.reporters))
        end
        local players, cells, sum = 0, 0, 0
        ns.CatchDB.EachCountedRecord(mapID, function(list)
            players = players + 1
            for _, cell in ipairs(list) do
                cells, sum = cells + 1, sum + cell.c
            end
        end)
        table.insert(parts, ("%d/%d/%d"):format(players, cells, sum))
    end
    return table.concat(parts, " ")
end

local EXPECTED = "1415 map c208 m20 6291:120:0.5769:12 6303:64:0.3077:12 12/40/208 1416 map c88 m8 6291:48:0.5455:8 "
    .. "6303:40:0.4545:8 8/16/88 1417 map c64 m8 6291:48:0.7500:8 6303:40:0.6250:8 8/16/64"
local EXPECTED_IMPORTED = "1415 map c24 m2 2/4/24 1416 map c20 m2 2/4/20 1417 map c16 m2 2/4/16"

test("the login's walk of the pool knowledge builds no index; the job does", function()
    Login(Records(12, 6))
    eq(ns.CatchDB.private.others, nil, "no index in the login's frame")
    eq(ns.Work.IsActive(JOB), true)
    advance(0)
    eq(ns.Work.IsActive(JOB), false)
    assert(ns.CatchDB.private.others, "built")
    eq(ns.CatchDB.private.others.walk, nil, "whole")
    eq(Numbers(), EXPECTED)
    eq(finished, 0, "no reader had to wait")
end)

test("a reader before the job's end gets the whole index, and the job is over", function()
    Login(Records(60, 6))
    run_frame()
    assert(ns.CatchDB.private.others.walk, "in the middle: 25 of 60")
    local early = Numbers()
    eq(finished, 1)
    eq(ns.Work.IsActive(JOB), false)
    ns.CatchDB.private.others = nil
    eq(Numbers(), early, "an index dropped without a job is built by its reader at once")
    eq(finished, 1)
end)

test("sharing off: only the imported records count, with or without the index", function()
    Login(Records(12, 6), { shareDB = false }, { [ID(2) .. "@0"] = true, [ID(5) .. "@0"] = true })
    eq(#ns.CatchDB.private.CountedKeys(), 2)
    eq(Numbers(), EXPECTED_IMPORTED)
    ns.Share.SetEnabled(true)
    eq(#ns.CatchDB.private.CountedKeys(), 12)
end)

test("the default login: nothing reads the index before the job built it", function()
    Login(Records(60, 6), {})
    for _ = 1, 30 do
        run_frame()
    end
    eq(ns.Work.IsActive(JOB), false)
    eq(finished, 0)
end)

test("a full store of 20,000 places is indexed at most 25 records a chunk", function()
    Login(Records(200, 100))
    local isImported, records = ns.Share.IsImported, 0
    ns.Share.IsImported = function(key) -- asked once for each record indexed
        records = records + 1
        return isImported(key)
    end
    local most = 0
    while ns.Work.IsActive(JOB) do
        records = 0
        run_frame()
        most = math.max(most, records)
    end
    ns.Share.IsImported = isImported
    eq(most, 25)
    eq(ns.CountKeys(ns.CatchDB.private.others.byRecord), 200)
    eq(ns.Work.Numbers(JOB).chunks, 9, "the 200 records and the own one")
end)

test("an error in a chunk: the next reader builds the rest", function()
    Login(Records(60, 6))
    local isImported, count = ns.Share.IsImported, 0
    ns.Share.IsImported = function(key)
        count = count + 1
        if count == 30 then
            error("a damaged record")
        end
        return isImported(key)
    end
    run_frame()
    run_frame()
    eq(#take_errors(), 1)
    eq(ns.Work.IsActive(JOB), false, "the job ended")
    assert(ns.CatchDB.private.others.walk, "not whole")
    Numbers()
    ns.Share.IsImported = isImported
    eq(ns.CatchDB.private.others.walk, nil, "whole")
    eq(ns.CountKeys(ns.CatchDB.private.others.byRecord), 59, "all but the damaged one")
end)

test("a record that changes in the middle of the build is indexed once", function()
    Login(Records(60, 6))
    run_frame()
    local shared = ns.db.shared
    local walk = ns.CatchDB.private.others.walk
    local first, last = walk.keys[1], walk.keys[60]
    -- One already indexed and one still waiting get a new version; one waiting goes; one comes.
    local gone, new = walk.keys[59], ID(61) .. "@0"
    for _, key in ipairs({ first, last }) do
        shared.records[key].builds = { ["1.60.1"] = { ["1415:3:11"] = catch_cell(9, 0, { [FISH] = { 9, 9 } }) } }
    end
    shared.records[gone] = nil
    shared.records[new] = { id = ID(61), epoch = 0, seq = 40, seen = 1, proof = ("a"):rep(16),
        builds = { ["1.60.1"] = { ["1415:3:12"] = catch_cell(9, 0, { [FISH] = { 9, 9 } }) } } }
    ns.Fire("SHARED_DATA_CHANGED", { first, last, gone, new }, shared)
    advance(0)
    local after = Numbers()
    eq(finished, 0)
    eq(ns.CountKeys(ns.CatchDB.private.others.byRecord), 60)
    eq(#ns.CatchDB.private.others.byRecord[last], 1)
    ns.CatchDB.private.others = nil
    eq(Numbers(), after, "as an index built from the start")
end)

test("sharing switched off and on between two chunks drops the index, and the build starts over", function()
    for _, early in ipairs({ true, false }) do
        Login(Records(60, 6))
        run_frame()
        ns.Share.SetEnabled(false)
        ns.Share.SetEnabled(true)
        eq(ns.CatchDB.private.others, nil, "dropped")
        if not early then
            advance(0)
        end
        local numbers = Numbers()
        ns.CatchDB.private.others = nil
        eq(numbers, Numbers(), early and "a reader right after it" or "after the job's end")
        eq(#take_errors(), 0)
    end
end)

test("an entry holds its cell, its place, its record's build and its prefix, the last two shared", function()
    Login(Records(12, 6))
    advance(0)
    local others = ns.CatchDB.private.others
    local srcs, ats, count = {}, {}, 0
    for unit, entries in pairs(others.byRecord) do
        local id = unit:match("^(%w+)@")
        for _, entry in ipairs(entries) do
            count = count + 1
            local fields = {}
            for field in pairs(entry) do
                table.insert(fields, field)
            end
            table.sort(fields)
            eq(table.concat(fields, " "), "at cell place src")
            same(entry.src, { id = id, build = "1.60.1", other = true })
            srcs[unit] = srcs[unit] or entry.src
            eq(entry.src, srcs[unit], "one src a record and build")
            ats[entry.at.prefix] = ats[entry.at.prefix] or entry.at
            eq(entry.at, ats[entry.at.prefix], "one at a prefix, across the records")
            local mapID, range = entry.at.prefix:match("^(%d+):(%d)")
            eq(entry.at.mapID, tonumber(mapID))
            eq(entry.at.range, tonumber(range))
            eq(others.byPrefix[entry.at.prefix][entry], true)
        end
    end
    eq(count, 40 + 16 + 16)
end)

test("a record that goes leaves none of its entries", function()
    Login(Records(12, 6))
    advance(0)
    local unit, others = ID(3) .. "@0", ns.CatchDB.private.others
    local gone = {}
    for _, entry in ipairs(others.byRecord[unit]) do
        gone[entry] = true
    end
    ns.db.shared.records[unit] = nil
    ns.Share.private.Changed(ns.db.shared, { unit })
    eq(others, ns.CatchDB.private.others, "the same index")
    eq(others.byRecord[unit], nil)
    for _, name in ipairs({ "byKey", "byPrefix" }) do
        for key, entries in pairs(others[name]) do
            assert(next(entries), name .. " " .. key .. ": no empty set")
            for entry in pairs(entries) do
                assert(not gone[entry], name .. " " .. key)
            end
        end
    end
end)
