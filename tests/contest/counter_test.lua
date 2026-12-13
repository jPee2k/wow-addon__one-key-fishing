-- Contest/Progress.lua (spec 025, research R10, R15): the Tastyfish counter, the fishing time of the contest and the
-- pace's forecast, the texts of the indicator's two lines and of the compact view's line.

local TASTY = 19807
fishing_rank = 150
set_realm_clock(realm_epoch(2026, 12, 13, 14, 0)) -- the contest's start
player_map_id = 1434 -- Stranglethorn: the fishing time counts there only
load_addon()
local L = ns.L
local Contest = ns.Contest
local DOT = " \194\183 "

local function bags(count)
    bag_items[TASTY] = count
    fire("BAG_UPDATE_DELAYED")
end

test("the count from the bags; 1:12 left before a forecast", function()
    advance(48 * 60) -- 14:48
    bags(2)
    local counter = Contest.Counter()
    eq(counter.count, 2, "two")
    eq(counter.goal, 40, "goal")
    eq(counter.left, 72 * 60, "72 minutes left")
    eq(counter.forecast, nil, "no forecast below 3 fish")
    local line1, line2, color2 = Contest.CounterLines()
    eq(line1, L["Tastyfish %d/%d"]:format(2, 40), "line 1")
    eq(line2, L["%s left"]:format("1:12"), "line 2")
    eq(color2, nil, "white")
end)

test("the fishing time grows only in fishing mode while the contest is on", function()
    eq(Contest.Counter() and ns.charDB.contest.fished, 0, "nothing yet")
    enter_fishing_mode()
    advance(200)
    bags(3)
    eq(Contest.Counter().forecast, nil, "3 fish but only 200 s fished")
    advance(100)
    local counter = Contest.Counter()
    near(ns.charDB.contest.fished, 300, "300 s fished")
    near(counter.forecast, (40 - 3) / (3 / 300), "the forecast at the pace")
    ns.Mode.Exit()
    advance(600)
    near(Contest.Counter() and ns.charDB.contest.fished, 300, "not out of fishing mode")
end)

test("the forecast's line, red when after the end", function()
    bags(30) -- 30 fish in 300 s: 10 left take 100 s
    local _, line2, color2 = Contest.CounterLines()
    eq(line2, L["~%s to 40"]:format("0:02") .. DOT .. "0:57", "~0:02 to 40, 0:57 left at 15:03")
    eq(color2, nil, "in time")
    bags(3) -- 37 left at 3 per 300 s: far past the end
    _, line2, color2 = Contest.CounterLines()
    eq(color2, "red", "late")
    eq(Contest.Counter().late, true, "late")
end)

test("at 40 and past it: green, bring them to Riggle", function()
    bags(45)
    local line1, line2, color2, color1 = Contest.CounterLines()
    eq(line1, L["Tastyfish %d/%d"]:format(45, 40), "45/40")
    eq(line2, L["Bring them to Riggle"], "bring them")
    eq(color2, "green", "green")
    eq(color1, "green", "the count green too")
    eq(Contest.CounterText(), line1 .. DOT .. line2, "the compact view joins them")
end)

test("after the win: Master Angler alone", function()
    ns.charDB.contest.won = true
    local line1, line2 = Contest.CounterLines()
    eq(line1, L["Master Angler"], "the title")
    eq(line2, nil, "one line")
    eq(Contest.CounterText(), L["Master Angler"], "compact")
    ns.charDB.contest.won = nil
end)

test("time fished outside Stranglethorn is no pace; a mark never counts past the end (review 2026-12-11)", function()
    set_realm_clock(realm_epoch(2027, 1, 3, 15, 0))
    local map = player_map_id
    player_map_id = 1429 -- Elwynn Forest
    enter_fishing_mode()
    local before = ns.Contest.Counter() and ns.charDB.contest.fished
    advance(600)
    eq(ns.Contest.Counter() and ns.charDB.contest.fished, before, "nothing counted elsewhere")
    player_map_id = 1434
    ns.Contest.Counter() -- the mark starts in the zone
    advance(59 * 60) -- 16:09: nine minutes past the end
    ns.Contest.Counter()
    near(ns.charDB.contest.fished, before + 50 * 60, "only up to 16:00")
    ns.Mode.Exit()
    player_map_id = map
    set_realm_clock(realm_epoch(2027, 1, 3, 15, 30)) -- the contest on again for the tests after
end)

test("the fishing time survives a /reload", function()
    local fished = ns.charDB.contest.fished
    login_with(OneKeyFishingDB, OneKeyFishingCharDB, false, true)
    near(ns.Contest.Counter() and ns.charDB.contest.fished, fished, "kept")
end)

test("ShowsCounter: main switch, its row, the contest on, in Stranglethorn Vale", function()
    local settings = ns.db.settings
    with({ { _G, "player_map_id", 1434 } }, function()
        eq(ns.Contest.ShowsCounter("indicator"), true, "indicator")
        eq(ns.Contest.ShowsCounter("compact"), true, "compact")
        settings.contestIndicator = false
        eq(ns.Contest.ShowsCounter("indicator"), false, "its row off")
        eq(ns.Contest.ShowsCounter("compact"), true, "the other row")
        settings.contestIndicator, settings.contestHelper = true, false
        eq(ns.Contest.ShowsCounter("compact"), false, "main switch off")
        settings.contestHelper = true
    end)
    with({ { _G, "player_map_id", 1429 } }, function()
        eq(ns.Contest.ShowsCounter("indicator"), false, "elsewhere")
    end)
end)
