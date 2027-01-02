-- The own record's problem report r (CatchDB/Report.lua and Settle's WriteReport, specs/041-author-reports research
-- R2, R3, R5, R10): the write at a settled cast, the auction items of the scan guard, the addon's own error entries,
-- the /okf debug line. The tests share one login, in order.

local FISH = 6291
OneKeyFishingDB = { shareNotice = true, settings = { shareDB = true } }
player_map_id = 1415
player_map_position = { 0.43, 0.78 }
fishing_rank = 230
load_addon()

local CatchDB, P = ns.CatchDB, ns.CatchDB.private
local shared = ns.db.shared
local build = P.BuildReport

local function own()
    return shared.records[shared.myID]
end

local function cast()
    fish_cast({ { FISH, 1 } })
    advance(5)
end

-- The report is built again only when an input changed (tests/catchdb/report_key_test.lua): Moved() tells it one did,
-- for a fake build and a log emptied by hand.
local errorsVersion, moves = ns.ErrorsVersion, 0
ns.ErrorsVersion = function() return errorsVersion() + moves end

local function Moved()
    moves = moves + 1
end

local function ClearLog()
    wipe(ns.GetErrors())
    Moved()
end

local function Guard(items)
    ns.db.scanGuard = { version = ns.version, items = items }
end

---------------------------------------------------------------------------
-- The write (Settle's WriteReport)
---------------------------------------------------------------------------
test("a settled cast writes the built report; the same report is not rewritten, a changed one is", function()
    local report = { v = 1, a = "x", u = { 5 } }
    P.BuildReport = function()
        return report
    end
    cast()
    eq(own().r, report, "written")
    report = { v = 1, a = "x", u = { 5 } }
    Moved()
    cast()
    assert(own().r ~= report, "the same content: the old table stays")
    report = { v = 1, a = "x", u = { 5, 6 } }
    Moved()
    cast()
    eq(own().r, report, "a changed report is written")
end)

test("a report of nil removes r; nothing outside a settled cast writes it", function()
    P.BuildReport = function()
        return nil
    end
    Moved()
    advance(120)
    eq(own().r ~= nil, true, "not before a cast")
    cast()
    eq(own().r, nil, "removed")
end)

test("a roll writes r into the new record at its next settled cast", function()
    local report = { v = 1, a = "x", u = { 7 } }
    P.BuildReport = function()
        return report
    end
    Moved()
    cast()
    local old = own()
    eq(old.r, report)
    P.Roll()
    eq(own().r, nil, "the new record starts without it")
    cast()
    eq(own().r, report, "written at its next settled cast")
end)

test("without the file (a game restart not yet made) a settled cast writes nothing and raises nothing", function()
    own().r = nil
    P.BuildReport = nil
    cast()
    eq(own().r, nil)
    eq(#take_errors(), 0)
end)

test("a failing build is recorded and keeps the report", function()
    P.BuildReport = function()
        return { v = 1, a = "x", u = { 8 } }
    end
    Moved()
    cast()
    P.BuildReport = function()
        error("broken")
    end
    ClearLog()
    cast()
    eq(own().r.u[1], 8, "kept")
    eq(#take_errors(), 1, "handed to the game's handler")
    eq(ns.GetErrors()[1].context, "CatchDB.WriteReport")
    P.BuildReport = build
    ClearLog()
end)

---------------------------------------------------------------------------
-- The auction part (Auction.UnansweredItems)
---------------------------------------------------------------------------
test("the guard's items of the running version, sorted, without the bundled ones, the 16 lowest", function()
    Guard({ [300] = "own", [100] = "shared", [200] = "bundled" })
    same(ns.Auction.UnansweredItems(), { 100, 200, 300 })
    ns.GameData.AuctionUnanswered[200] = true
    same(ns.Auction.UnansweredItems(), { 100, 300 }, "the bundled list's left out")
    ns.GameData.AuctionUnanswered[200] = nil
    local many = {}
    for id = 40, 1, -1 do
        many[id] = "own"
    end
    Guard(many)
    local ids = ns.Auction.UnansweredItems()
    eq(#ids, 16)
    eq(ids[1], 1)
    eq(ids[16], 16)
end)

test("an earlier version's guard gives none and is not emptied", function()
    ns.db.scanGuard = { version = "0.9.0", items = { [5] = "own" } }
    same(ns.Auction.UnansweredItems(), {})
    eq(ns.db.scanGuard.items[5], "own", "left as it is")
    eq(ns.db.scanGuard.version, "0.9.0")
end)

test("the build puts the items into u with the format and the version; nothing gives nil", function()
    ClearLog()
    Guard({ [12345] = "own" })
    same(P.BuildReport(), { v = 1, a = ns.version, u = { 12345 } })
    Guard({})
    eq(P.BuildReport(), nil, "an empty guard and an empty log")
end)

---------------------------------------------------------------------------
-- The error part
---------------------------------------------------------------------------
local OWN = "Interface/AddOns/OneKeyFishing/"

-- A function of a file in an addon's folder, as the game names it.
local function FileFunction(path, body)
    return assert(loadstring("return function(...) " .. body .. " end", "@Interface/AddOns/" .. path))()
end

local OwnFail = FileFunction("OneKeyFishing/Catch/Stats.lua", "local t = nil; return t.cells")
local OtherFail = FileFunction("OneKeyFishingExtra/Hook.lua", "error('their bug')")
local OtherViaOwn = FileFunction("OneKeyFishing/Core/Hooks.lua", "local f = ...; return f()")

test("a handler error of the addon's file is reported, cleaned, with its stack lines of the addon's folder", function()
    ClearLog()
    Guard({})
    ns.Safe("FISH_CAUGHT", OwnFail)
    take_errors()
    local r = P.BuildReport()
    eq(#r.e, 1)
    local entry = r.e[1]
    eq(entry.x, "FISH_CAUGHT")
    assert(entry.m:find("^Catch/Stats.lua:1: attempt to index"), entry.m)
    eq(entry.n, 1)
    eq(entry.s[1], "Catch/Stats.lua:1")
    for _, line in ipairs(entry.s) do
        assert(not line:find("AddOns", 1, true), line)
    end
    assert(#entry.s <= 4)
    eq(r.u, nil)
end)

test("an error whose closest addon folder is another addon's is not reported, even with the addon's code after it",
    function()
        ClearLog()
        ns.Safe("SHARE_STATUS", OtherViaOwn, OtherFail)
        take_errors()
        eq(#ns.GetErrors(), 1, "recorded in the log")
        eq(P.BuildReport(), nil, "but not reported")
    end)

test("blocked actions are reported even without a line of the addon; their state line is no stack line", function()
    ClearLog()
    ns.RecordEntry("ADDON_ACTION_FORBIDDEN", "function: 0x1234",
        "in combat: yes, last addon menu: x 3 s ago, addon line: " .. OWN .. "UI/Widgets.lua:535\n[C]: in function 'x'")
    ns.RecordEntry("ADDON_ACTION_BLOCKED", "function: 0x5678", "in combat: no")
    ns.RecordEntry("INTERFACE_ACTION_BLOCKED", OWN .. "UI/Widgets.lua:535",
        "in combat: yes\n" .. OWN .. "UI/Widgets.lua:535: in function <" .. OWN .. "UI/Widgets.lua:530>")
    local e = P.BuildReport().e
    eq(#e, 3)
    eq(e[1].x, "INTERFACE_ACTION_BLOCKED", "newest first")
    eq(e[1].m, "UI/Widgets.lua:535", "its lead as the cleaned message")
    same(e[1].s, { "UI/Widgets.lua:535" })
    eq(e[2].x, "ADDON_ACTION_BLOCKED")
    eq(e[2].s, nil)
    eq(e[3].x, "ADDON_ACTION_FORBIDDEN")
    eq(e[3].s, nil, "the state line is not a stack line")
end)

test("twelve entries give the 10 newest; long ones stop at 2,048 bytes; the log is unchanged", function()
    ClearLog()
    for i = 1, 12 do
        ns.RecordEntry("ADDON_ACTION_BLOCKED", "f" .. i, "")
    end
    local e = P.BuildReport().e
    eq(#e, 10)
    eq(e[1].m, "f12")
    eq(e[10].m, "f3")
    ClearLog()
    for i = 1, 10 do
        ns.RecordEntry("ADDON_ACTION_BLOCKED", ("m"):rep(158) .. string.format("%02d", i),
            OWN .. "Catch/Stats.lua:1: in\n" .. OWN .. "Catch/Stats.lua:2: in\n" .. OWN .. "Catch/Stats.lua:3: in\n"
            .. OWN .. "Catch/Stats.lua:4: in\n" .. OWN .. "Catch/Stats.lua:5: in")
    end
    local before = {}
    for i, entry in ipairs(ns.GetErrors()) do
        before[i] = { entry.context, entry.message, entry.stack, entry.count }
    end
    e = P.BuildReport().e
    -- 20 + 160 + 4 * 17 = 248 bytes each: 8 fit (1,984), a 9th would take 2,232
    eq(#e, 8)
    eq(#e[1].s, 4, "at most 4 stack lines")
    for i, entry in ipairs(ns.GetErrors()) do
        same({ entry.context, entry.message, entry.stack, entry.count }, before[i], "the log unchanged")
    end
    ClearLog()
end)

test("a quoted name and a UTF-8 text in a message come out masked (SC-003)", function()
    ClearLog()
    ns.RecordEntry("ADDON_ACTION_BLOCKED", "whisper to 'Jane Doe' said \208\154\208\190", "")
    eq(P.BuildReport().e[1].m, "whisper to '?' said ????")
    ClearLog()
end)

---------------------------------------------------------------------------
-- The /okf debug line
---------------------------------------------------------------------------
local function DebugLines()
    local _, text = ns.Debug.Report()
    local section = text:match("Shared database[^\n]*\n(.-)\n\n") or text
    return section
end

test("the debug line names what the record carries and whether it is sent", function()
    own().r = nil
    eq(CatchDB.DescribeReport(), "report: none")
    own().r = { v = 1, a = "x", u = { 5 }, e = { { x = "a", m = "b", n = 1 }, { x = "c", m = "d", n = 1 } } }
    eq(CatchDB.DescribeReport(), "report: 2 error(s), 1 auction item(s) in the own record; sent: yes")
    assert(DebugLines():find("report: 2 error(s), 1 auction item(s) in the own record; sent: yes", 1, true),
        DebugLines())
    ns.Share.SetEnabled(false)
    eq(CatchDB.DescribeReport(), "report: 2 error(s), 1 auction item(s) in the own record; sent: no (sharing off)")
    ns.Share.SetEnabled(true)
end)

test("without the file the section says so and raises nothing", function()
    local describe = CatchDB.DescribeReport
    CatchDB.DescribeReport = nil
    assert(DebugLines():find("report: not loaded (restart the game)", 1, true), DebugLines())
    CatchDB.DescribeReport = describe
    eq(#take_errors(), 0)
end)
