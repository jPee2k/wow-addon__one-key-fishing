-- Contest/Schedule.lua: the game's calendar stands on November 2004 until the player first opens it (seen 2027-01-02),
-- where the contest's month is not loaded: the addon puts it on the current month once a session. The tests each log
-- in anew.

local NOW = realm_epoch(2026, 12, 12, 14, 30)
local HOLIDAY = { eventID = 301, calendarType = "HOLIDAY",
    startTime = { year = 2026, month = 12, monthDay = 13, hour = 15, minute = 0 },
    endTime = { year = 2026, month = 12, monthDay = 13, hour = 17, minute = 0 } }

local function Login(view, clock)
    forget_addon()
    OneKeyFishingCharDB = {}
    calendar_events = { ["2026-12-13"] = { HOLIDAY } }
    calendar_abs_month, calendar_view = {}, view
    if clock then
        set_realm_clock(clock)
    else
        realm_clock = nil
    end
    load_addon()
end

test("November 2004: the current month is shown and the contest read, without the calendar window", function()
    Login({ month = 11, year = 2004 }, NOW)
    same(calendar_abs_month, { { 12, 2026 } }, "moved once")
    eq(ns.Contest.Current().fromCalendar, true, "listed")
    eq(ns.Contest.Current().start, realm_epoch(2026, 12, 13, 15, 0), "the calendar's start")
end)

test("once a session: a month the player pages to later stays", function()
    Login({ month = 11, year = 2004 }, NOW)
    calendar_view = { month = 3, year = 2027 }
    fire("CALENDAR_UPDATE_EVENT_LIST")
    eq(#calendar_abs_month, 1, "not moved again")
    eq(calendar_view.month, 3, "the player's month")
end)

test("an open calendar window is never moved", function()
    with({ { _G, "CalendarFrame", { IsShown = function() return true end } } }, function()
        Login({ month = 11, year = 2004 }, NOW)
        eq(#calendar_abs_month, 0)
    end)
end)

test("the month beside the current one is loaded: nothing moves", function()
    Login({ month = 11, year = 2026 }, NOW)
    eq(#calendar_abs_month, 0)
    eq(ns.Contest.Current().fromCalendar, true)
end)

test("no realm clock at the login: the calendar's next event moves it", function()
    Login({ month = 11, year = 2004 }, nil)
    eq(#calendar_abs_month, 0, "no clock yet")
    set_realm_clock(NOW)
    fire("CALENDAR_UPDATE_EVENT_LIST")
    same(calendar_abs_month, { { 12, 2026 } })
    eq(ns.Contest.Current().fromCalendar, true)
end)

test("a month that cannot be read at the login: the calendar's next event moves it", function()
    with({ { secret_values, 11, true } }, function()
        Login({ month = 11, year = 2004 }, NOW)
        eq(#calendar_abs_month, 0, "secret")
    end)
    fire("CALENDAR_UPDATE_EVENT_LIST")
    same(calendar_abs_month, { { 12, 2026 } })
    eq(ns.Contest.Current().fromCalendar, true)
end)

test("no clock or no readable month at the login and no calendar event: the contest's check moves it", function()
    Login({ month = 11, year = 2004 }, nil)
    set_realm_clock(NOW)
    ns.Contest.Check()
    same(calendar_abs_month, { { 12, 2026 } }, "the clock came")
    eq(ns.Contest.Current().fromCalendar, true)
    with({ { secret_values, 11, true } }, function()
        Login({ month = 11, year = 2004 }, NOW)
        ns.Contest.Check()
        eq(#calendar_abs_month, 0, "still secret")
    end)
    ns.Contest.Check()
    same(calendar_abs_month, { { 12, 2026 } }, "the month came")
    eq(ns.Contest.Current().fromCalendar, true)
end)

test("with the helper off the calendar is left alone", function()
    forget_addon()
    OneKeyFishingCharDB = {}
    calendar_abs_month, calendar_view = {}, { month = 11, year = 2004 }
    load_addon(function() OneKeyFishingDB = { settings = { contestHelper = false } } end)
    fire("CALENDAR_UPDATE_EVENT_LIST")
    eq(#calendar_abs_month, 0)
end)
