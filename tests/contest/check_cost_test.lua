-- Contest/Schedule.lua (specs/044-performance, FR-012): the game calendar, a server request, is opened once a session
-- and only for a player who uses the contest helper: at the login with it on, when it is switched on, or when the
-- contest window opens. One check works the contest out once and keeps one timer.

local SUNDAY = realm_epoch(2026, 12, 13, 14, 0)
set_realm_clock(realm_epoch(2026, 12, 12, 14, 30))
calendar_events = { ["2026-12-13"] = { { eventID = 301, calendarType = "HOLIDAY", title = "Extravaganza",
    startTime = { year = 2026, month = 12, monthDay = 13, hour = 15, minute = 0 },
    endTime = { year = 2026, month = 12, monthDay = 13, hour = 17, minute = 0 } } } }

local function Login(helper)
    forget_addon()
    calendar_opened = 0
    OneKeyFishingCharDB = {}
    OneKeyFishingDB = { shareNotice = true, shareNoticeChannel = true, settings = { contestHelper = helper } }
    load_addon()
    advance(5)
end

local function Switch(on)
    ns.db.settings.contestHelper = on
    ns.Fire("SETTINGS_CHANGED", "contestHelper")
end

test("the helper on: the login opens the calendar, once a session", function()
    Login(true)
    eq(calendar_opened, 1)
    eq(ns.Contest.Current().start, SUNDAY + 3600, "corrected")
    Switch(false)
    Switch(true)
    ns.ContestWindow.Open()
    eq(calendar_opened, 1)
end)

test("the helper off: nothing is asked, the schedule is the clock's", function()
    Login(false)
    eq(calendar_opened, 0)
    eq(ns.Contest.Current().start, SUNDAY)
    eq(ns.Contest.Current().fromCalendar, false)
end)

test("switching the helper on opens it", function()
    Login(false)
    Switch(true)
    eq(calendar_opened, 1)
    eq(ns.Contest.Current().start, SUNDAY + 3600)
end)

test("the contest window opens it with the helper off, and the calendar's answer corrects the times", function()
    Login(false)
    local events = calendar_events
    calendar_events = {} -- the month comes later
    ns.ContestWindow.Open()
    eq(calendar_opened, 1)
    eq(ns.Contest.Current().start, SUNDAY)
    calendar_events = events
    fire("CALENDAR_UPDATE_EVENT_LIST")
    eq(ns.Contest.Current().start, SUNDAY + 3600)
    ns.ContestWindow.Open(2)
    Switch(true)
    eq(calendar_opened, 1, "once")
end)

---------------------------------------------------------------------------
-- The check
---------------------------------------------------------------------------
-- How many times the contest is worked out while fn runs (each is a table of its own), and the timers armed.
local function Cost(fn)
    local seen, asked, armed, current, after = {}, 0, 0, ns.Contest.Current, C_Timer.After
    with({ { ns.Contest, "Current", function(...)
        local contest = current(...)
        if not seen[contest] then
            seen[contest], asked = true, asked + 1
        end
        return contest
    end }, { C_Timer, "After", function(...)
        armed = armed + 1
        return after(...)
    end } }, fn)
    return asked, armed
end

test("one check works the contest out once and leaves a timer pending for the same moment", function()
    fishing_rank = 150
    Login(true)
    ns.Contest.Check()
    local asked, armed = Cost(function() ns.Contest.Check() end)
    eq(asked, 1)
    eq(armed, 0)
    asked = Cost(function() fire("PLAYER_REGEN_ENABLED") end)
    eq(asked, 1, "a fight's end")
end)

test("an earlier moment arms a new timer; a timer that fired arms the next one", function()
    Login(true)
    local checks, check = 0, ns.Contest.Check
    ns.Contest.Check = function(...)
        checks = checks + 1
        return check(...)
    end
    set_realm_clock(SUNDAY + 3600 - 1800) -- in the last hour: every 15 s from now on
    local _, armed = Cost(function() ns.Contest.Check() end)
    eq(armed, 1)
    checks = 0
    advance(46)
    eq(checks, 3, "three times in a row")
    advance(900)
    assert(checks > 50, "the old timer of 15 minutes changed nothing: " .. checks)
    assert(checks < 70, "one chain: " .. checks)
end)

test("without the realm's clock the check comes back every 15 s, 8 times", function()
    Login(true)
    local checks, check = 0, ns.Contest.Check
    ns.Contest.Check = function(...)
        checks = checks + 1
        return check(...)
    end
    with({ { C_DateAndTime, "GetCurrentCalendarTime", function() return nil end } }, function()
        advance(3600)
    end)
    assert(checks >= 9, "asked again: " .. checks)
end)

test("the calendar's answer for a contest new to the session is used by the check that read it", function()
    Login(true)
    set_realm_clock(SUNDAY + 5 * 3600) -- the turn-in is over: next week's contest
    calendar_events["2026-12-20"] = { { eventID = 301, calendarType = "HOLIDAY", title = "Extravaganza",
        startTime = { year = 2026, month = 12, monthDay = 20, hour = 16, minute = 0 },
        endTime = { year = 2026, month = 12, monthDay = 20, hour = 18, minute = 0 } } }
    eq(ns.Contest.Current().fromCalendar, false)
    eq((Cost(function() ns.Contest.Check() end)), 2)
    eq(ns.Contest.Current().fromCalendar, true, "never the answer kept from before")
end)

test("the helper off: no notice, but a pin owed from a fight is dropped", function()
    set_realm_clock(SUNDAY + 1800)
    Login(false)
    local pins, notices = 0, 0
    ns.On("CONTEST_NOTICE", function() notices = notices + 1 end)
    with({ { ns.MapPin, "Set", function() pins = pins + 1 end } }, function()
        local _, char = ns.Contest.private.State(ns.Contest.Current())
        char.pinOwed = true
        ns.Contest.Check()
        eq(char.pinOwed, nil)
        ns.db.settings.contestHelper = true
        ns.Contest.Check()
    end)
    eq(pins, 0)
    ns.db.settings.contestHelper = false
    notices = 0
    ns.Contest.Check()
    eq(notices, 0)
end)
