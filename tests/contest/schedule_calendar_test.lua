-- Contest/Schedule.lua (spec 025, research R3): the game calendar corrects the contest's time when it lists holiday
-- 301 on the contest's Sunday; anything else changes nothing.

local SUNDAY = realm_epoch(2026, 12, 13, 14, 0)
set_realm_clock(realm_epoch(2026, 12, 12, 14, 30))
load_addon()
local Contest = ns.Contest
local Read = Contest.private.ReadCalendar

local function holiday(id, kind, startHour, stopHour)
    return { eventID = id, calendarType = kind, title = "Stranglethorn Fishing Extravaganza",
        startTime = { year = 2026, month = 12, monthDay = 13, hour = startHour, minute = 0 },
        endTime = { year = 2026, month = 12, monthDay = 13, hour = stopHour, minute = 0 } }
end

local function list(...)
    calendar_events = { ["2026-12-13"] = { ... } }
    Read()
    return Contest.Current()
end

test("the calendar is opened once at login, never moved to another month", function()
    eq(calendar_opened, 1, "OpenCalendar once")
    eq(#calendar_abs_month, 0, "no SetAbsMonth")
end)

test("holiday 301 at 15:00-17:00 moves that contest; its ID stays the clock's", function()
    local c = list(holiday(301, "HOLIDAY", 15, 17))
    eq(c.start, SUNDAY + 3600, "start from the calendar")
    eq(c.stop, SUNDAY + 3 * 3600, "end from the calendar")
    eq(c.turnInEnd, SUNDAY + 4 * 3600, "turn-in one hour after")
    eq(c.fromCalendar, true, "from the calendar")
    eq(c.id, SUNDAY, "the same contest")
end)

test("another event, another ID or another kind change nothing", function()
    local c = list(holiday(479, "HOLIDAY", 15, 17), holiday(301, "PLAYER", 15, 17))
    eq(c.start, SUNDAY, "the clock's start")
    eq(c.fromCalendar, false, "not from the calendar")
end)

test("no event: the clock's Sunday stands, an earlier correction is dropped", function()
    list(holiday(301, "HOLIDAY", 15, 17))
    local c = list()
    eq(c.start, SUNDAY, "the clock's start")
    eq(c.fromCalendar, false, "the correction is gone")
end)

test("a secret event ID, chat lockdown or no calendar API change nothing", function()
    with({ { secret_values, 301, true } }, function()
        eq(list(holiday(301, "HOLIDAY", 15, 17)).fromCalendar, false, "secret")
    end)
    calendar_events = {}
    Read()
    with({ { _G, "chat_lockdown", true } }, function()
        eq(list(holiday(301, "HOLIDAY", 15, 17)).fromCalendar, false, "lockdown")
    end)
    with({ { _G, "C_Calendar", {} } }, function()
        eq(list(holiday(301, "HOLIDAY", 15, 17)).fromCalendar, false, "no API")
    end)
end)

test("the month offset is counted from the month the calendar shows", function()
    calendar_events = {}
    Read()
    with({ { _G, "calendar_view", { month = 11, year = 2026 } } }, function()
        eq(list(holiday(301, "HOLIDAY", 15, 17)).fromCalendar, true, "November shown, December's Sunday read")
    end)
    eq(#calendar_abs_month, 0, "still no SetAbsMonth")
end)

test("CALENDAR_UPDATE_EVENT_LIST reads the calendar", function()
    calendar_events = { ["2026-12-13"] = { holiday(301, "HOLIDAY", 13, 15) } }
    fire("CALENDAR_UPDATE_EVENT_LIST")
    eq(Contest.Current().start, SUNDAY - 3600, "moved an hour earlier")
end)

test("a contest moved earlier is on at its own start", function()
    calendar_events = { ["2026-12-13"] = { holiday(301, "HOLIDAY", 13, 15) } }
    Read()
    set_realm_clock(realm_epoch(2026, 12, 13, 13, 30))
    eq(Contest.Current().phase, "on", "13:30 is on")
    set_realm_clock(realm_epoch(2026, 12, 13, 15, 30))
    eq(Contest.Current().phase, "turnin", "15:30 is the turn-in hour")
end)

test("the calendar paged months away keeps the correction (review 2026-12-11)", function()
    local c = list(holiday(301, "HOLIDAY", 15, 17))
    eq(c.fromCalendar, true, "corrected")
    calendar_view = { month = 3, year = 2027 } -- three months ahead: December's events are not loaded there
    calendar_events = {}
    Read()
    eq(Contest.Current().fromCalendar, true, "still corrected")
    calendar_view = { month = 11, year = 2026 } -- the month before: December is loaded beside it
    Read()
    eq(Contest.Current().fromCalendar, false, "a loaded month without it drops the correction")
    calendar_view = nil
end)

test("a daylight saving change after the read moves the calendar's times with the clock (review 2026-12-11)", function()
    -- Saturday 22:00 at UTC-4: the calendar lists Sunday 14:00-16:00.
    set_realm_clock(realm_epoch(2026, 12, 12, 22, 0, -4 * 3600), -4 * 3600)
    list(holiday(301, "HOLIDAY", 14, 16))
    -- Sunday 3:00: the clocks went back to UTC-5; the contest starts at 14:00 of the new wall clock.
    set_realm_clock(realm_epoch(2026, 12, 13, 3, 0, -5 * 3600), -5 * 3600)
    local c = Contest.Current()
    eq(c.fromCalendar, true, "still the calendar's")
    eq(c.start, realm_epoch(2026, 12, 13, 14, 0, -5 * 3600), "14:00 at UTC-5")
    eq(c.stop, realm_epoch(2026, 12, 13, 16, 0, -5 * 3600), "16:00 at UTC-5")
    set_realm_clock(realm_epoch(2026, 12, 12, 14, 30))
    calendar_events = {}
    Read()
end)

test("a session across a Sunday reads the calendar for the next contest at the check (review 2026-12-11)", function()
    calendar_events = {}
    Read() -- this week's contest read: not listed
    set_realm_clock(realm_epoch(2026, 12, 13, 18, 0)) -- the turn-in hour is over: next week's contest
    calendar_events = { ["2026-12-20"] = { { eventID = 301, calendarType = "HOLIDAY",
        startTime = { year = 2026, month = 12, monthDay = 20, hour = 15, minute = 0 },
        endTime = { year = 2026, month = 12, monthDay = 20, hour = 17, minute = 0 } } } }
    eq(Contest.Current().fromCalendar, false, "not read yet")
    Contest.Check()
    local c = Contest.Current()
    eq(c.fromCalendar, true, "read by the check")
    eq(c.start, realm_epoch(2026, 12, 20, 15, 0), "the calendar's 15:00")
    set_realm_clock(realm_epoch(2026, 12, 12, 14, 30))
    calendar_events = {}
    Read()
end)
