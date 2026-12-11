-- Contest/Schedule.lua (spec 025, research R2): the next contest from the realm clock, its phases and its ID; the
-- switches and the saved state of a contest (T010).

load_addon()
local Contest = ns.Contest
local X = ns.GameData.Extravaganza

-- 2026-12-12 is a Saturday, 2026-12-13 the contest's Sunday.
local SUNDAY_START = realm_epoch(2026, 12, 13, 14, 0)

local function at(year, month, day, hour, minute, offset)
    set_realm_clock(realm_epoch(year, month, day, hour, minute, offset), offset)
    return Contest.Current()
end

test("Saturday 14:30: the next contest is Sunday 14:00-16:00, turn-in until 17:00, before", function()
    local c = at(2026, 12, 12, 14, 30)
    eq(c.start, SUNDAY_START, "start")
    eq(c.stop, SUNDAY_START + 2 * 3600, "stop")
    eq(c.turnInEnd, SUNDAY_START + 3 * 3600, "turn-in end")
    eq(c.phase, "before", "phase")
    eq(c.id, SUNDAY_START, "the ID is the start in the realm's wall time (the epoch at offset 0)")
    eq(c.fromCalendar, false, "the clock's")
    eq(c.dayFrom, realm_epoch(2026, 12, 13, 13, 0), "the contest day opens at 13:00")
    eq(Contest.Phase(), "before", "Phase()")
end)

test("the phases across the Sunday, one ID for the contest", function()
    local cases = {
        { 13, 59, "before" }, { 14, 0, "on" }, { 15, 59, "on" }, { 16, 0, "turnin" }, { 16, 59, "turnin" },
    }
    for _, case in ipairs(cases) do
        local c = at(2026, 12, 13, case[1], case[2])
        eq(c.phase, case[3], ("%d:%02d"):format(case[1], case[2]))
        eq(c.id, SUNDAY_START, "the same contest at " .. case[1] .. ":" .. case[2])
    end
end)

test("at 17:00 and on Monday the next week's contest is the one", function()
    local next = SUNDAY_START + 7 * 86400
    local c = at(2026, 12, 13, 17, 0)
    eq(c.id, next, "Sunday 17:00")
    eq(c.phase, "before", "before the next")
    eq(at(2026, 12, 14, 9, 0).id, next, "Monday")
end)

test("a realm 8 h ahead of the server's epoch: the realm's Sunday 14:00 rules", function()
    local offset = 8 * 3600
    local c = at(2026, 12, 13, 13, 30, offset)
    eq(c.start, realm_epoch(2026, 12, 13, 14, 0, offset), "the realm's 14:00")
    eq(c.start - GetServerTime(), 1800, "30 minutes to go")
    eq(c.phase, "before", "phase")
    eq(at(2026, 12, 13, 14, 1, -5 * 3600).phase, "on", "a realm behind the epoch")
end)

test("across a month's and a year's end", function()
    eq(at(2026, 10, 31, 20, 0).start, realm_epoch(2026, 11, 1, 14, 0), "Saturday 31 October")
    eq(at(2026, 12, 31, 9, 0).start, realm_epoch(2027, 1, 3, 14, 0), "Thursday 31 December")
end)

test("the server's seconds do not move the realm offset by a minute", function()
    set_realm_clock(realm_epoch(2026, 12, 13, 13, 59) + 45)
    eq(Contest.Current().start, SUNDAY_START, "13:59:45 still gives 14:00")
    eq(Contest.Current().start - GetServerTime(), 15, "15 seconds left")
end)

test("the calendar's minute lagging the epoch by seconds keeps the offset and the ID (review 2026-12-11)", function()
    set_realm_clock(realm_epoch(2026, 12, 13, 14, 30) + 2) -- 14:30:02
    local id = Contest.Current().id
    local wall = C_DateAndTime.GetCurrentCalendarTime()
    local lagging = { year = wall.year, month = wall.month, monthDay = wall.monthDay, weekday = wall.weekday,
        hour = wall.hour, minute = wall.minute - 1 } -- the calendar has not turned 14:30 yet
    with({ { C_DateAndTime, "GetCurrentCalendarTime", function() return lagging end } }, function()
        eq(Contest.Current().id, id, "the same contest")
        eq(Contest.Current().start, SUNDAY_START, "the same start")
    end)
end)

test("a daylight saving change on the contest's Sunday keeps the ID and the saved state (review 2026-12-11)", function()
    local c = at(2026, 12, 13, 1, 0, 0)
    Contest.Check()
    ns.db.contest.Realm.shown.d1 = true
    local later = at(2026, 12, 13, 3, 0, 3600) -- the realm's clock jumped an hour
    eq(later.id, c.id, "the same ID")
    Contest.Check()
    eq(ns.db.contest.Realm.shown.d1, true, "the d1 notice stays given")
end)

test("a realm in another time zone keeps its own notices and contest (review 2026-12-11)", function()
    local east = at(2026, 12, 13, 9, 0, -5 * 3600)
    Contest.private.State(east).shown.h1 = true
    realm_name = "Pacific"
    local west = at(2026, 12, 13, 9, 0, -8 * 3600)
    eq(west.id, east.id, "the same contest ID")
    eq(Contest.private.State(west).shown.h1, nil, "nothing shown on the other realm")
    -- An Oceanic realm already on next week's contest: the other realms' tables stay as they are.
    realm_name = "Oceanic"
    local oceanic = at(2026, 12, 13, 18, 0, 11 * 3600) -- past its turn-in hour
    eq(oceanic.id ~= east.id, true, "next week's contest there")
    Contest.private.State(oceanic)
    eq(ns.db.contest.Realm.shown.h1, true, "the first realm's kept")
    eq(ns.db.contest.Realm.id, east.id, "with its contest")
    realm_name = "Realm"
end)

test("no clock (the API gives nothing): no contest, no error", function()
    with({ { _G, "realm_clock", nil } }, function()
        eq(Contest.Current(), nil, "nothing")
        eq(Contest.Phase(), nil, "no phase")
    end)
end)

test("the switches: IsOn, Enabled with Fishing, InZone by the map's parent chain", function()
    at(2026, 12, 12, 14, 30)
    local settings = ns.db.settings
    eq(Contest.IsOn(), true, "on by default")
    with({ { _G, "fishing_rank", nil } }, function()
        eq(Contest.Enabled(), false, "no Fishing")
    end)
    with({ { _G, "fishing_rank", 150 } }, function()
        eq(Contest.Enabled(), true, "with Fishing")
        settings.contestHelper = false
        eq(Contest.IsOn(), false, "main switch off")
        eq(Contest.Enabled(), false, "nothing with the main switch off")
        settings.contestHelper = true
    end)
    with({ { _G, "player_map_id", X.MAP } }, function()
        eq(Contest.InZone(), true, "Stranglethorn Vale")
    end)
    with({ { _G, "player_map_id", 9999 }, { map_parents, 9999, X.MAP } }, function()
        eq(Contest.InZone(), true, "a cave under it")
    end)
    with({ { _G, "player_map_id", 1429 } }, function()
        eq(Contest.InZone(), false, "Elwynn Forest")
    end)
    with({ { _G, "player_map_id", nil } }, function()
        eq(Contest.InZone(), false, "no map")
    end)
end)

test("the saved state: replaced when the contest changes, the title's end carried while ahead", function()
    local State = Contest.private.State
    local c = at(2026, 12, 12, 14, 30)
    local account, char = State(c)
    eq(account.id, c.id, "the account's table names the contest")
    eq(char.id, c.id, "the character's too")
    account.shown.d1 = true
    char.pinned, char.fished, char.titleUntil = true, 120, c.start + 10 * 86400
    local again = State(c)
    eq(again.shown.d1, true, "kept for the same contest")
    local nextWeek = at(2026, 12, 20, 9, 0)
    local account2, char2 = State(nextWeek)
    eq(account2.shown.d1, nil, "a new contest starts with nothing shown")
    eq(char2.pinned, nil, "nor pinned")
    eq(char2.fished, 0, "no fishing time")
    eq(char2.titleUntil, c.start + 10 * 86400, "the title's end carried: still ahead")
    char2.titleUntil = GetServerTime() - 1
    local _, char3 = State(at(2026, 12, 27, 9, 0))
    eq(char3.titleUntil, nil, "a past title's end is not carried")
end)

test("a placeholder calendar time at login is no clock (review 2026-12-11)", function()
    with({ { C_DateAndTime, "GetCurrentCalendarTime", function()
        return { year = 0, month = 1, monthDay = 1, weekday = 1, hour = 0, minute = 0 }
    end } }, function()
        eq(Contest.Current(), nil, "no contest from year 0")
    end)
    eq(Contest.Current() ~= nil, true, "the real clock again")
end)

test("the rewards a rare fish names are asked at login (review 2026-12-11)", function()
    local asked = {}
    for _, id in ipairs(item_load_requests) do
        asked[id] = true
    end
    eq(asked[19969] and asked[19971] and asked[19972], true, "the three rewards")
end)
