-- Contest/Schedule.lua (spec 025, research R4): times as the player's game clock shows them (realm or local time,
-- 24 or 12 hours), the weekday and the 12 hour marks from the addon's texts, the countdowns.

local OFFSET = 3 * 3600 -- the realm's wall time is 3 h ahead of the epoch
set_realm_clock(realm_epoch(2026, 12, 12, 10, 0, OFFSET), OFFSET)
load_addon()
local Contest = ns.Contest
local L = ns.L
local START = realm_epoch(2026, 12, 13, 14, 0, OFFSET)

local function cvars(localTime, military)
    C_CVar.SetCVar("timeMgrUseLocalTime", localTime and "1" or "0")
    C_CVar.SetCVar("timeMgrUseMilitaryTime", military and "1" or "0")
end

-- The local clock: a fixed answer, 2 h behind the realm (the machine's own zone plays no part).
local function local_date(_, epoch)
    local t = os.date("!*t", epoch + OFFSET - 2 * 3600)
    return t
end

test("realm time, 24 and 12 hours", function()
    cvars(false, true)
    eq(Contest.TimeText(START), "14:00", "24 h")
    cvars(false, false)
    eq(Contest.TimeText(START), "2:00 PM", "12 h")
    eq(Contest.TimeText(START - 14 * 3600), "12:00 AM", "midnight")
    eq(Contest.TimeText(START - 2 * 3600), "12:00 PM", "noon")
end)

test("local time when the clock shows it", function()
    with({ { _G, "date", local_date } }, function()
        cvars(true, true)
        eq(Contest.TimeText(START), "12:00", "the local clock")
        cvars(true, false)
        eq(Contest.TimeText(START), "12:00 PM", "12 h")
    end)
end)

test("the weekday from the addon's texts", function()
    cvars(false, true)
    eq(Contest.DayText(START), "Sunday 14:00", "realm")
    with({ { _G, "date", local_date } }, function()
        cvars(true, true)
        eq(Contest.DayText(START - 13 * 3600), "Saturday 23:00", "local: still Saturday")
    end)
    cvars(false, true)
end)

test("countdowns in days, hours and minutes", function()
    eq(Contest.CountdownText(2 * 86400 + 5 * 3600 + 10), L["in %d d %d h"]:format(2, 5), "2 d 5 h")
    eq(Contest.CountdownText(3 * 86400), L["in %d d"]:format(3), "3 d")
    eq(Contest.CountdownText(23 * 3600 + 30 * 60), L["in %d h %d min"]:format(23, 30), "23 h 30 min")
    eq(Contest.CountdownText(3 * 3600 + 20 * 60), L["in %d h %d min"]:format(3, 20), "3 h 20 min")
    eq(Contest.CountdownText(3590), L["in %d h"]:format(1), "59 min 50 s rounds to 1 h")
    eq(Contest.CountdownText(30 * 60), L["in %d min"]:format(30), "30 min")
    eq(Contest.CountdownText(60), L["in %d min"]:format(1), "1 min")
    eq(Contest.CountdownText(10), L["in %d min"]:format(1), "seconds: 1 min")
    eq(Contest.CountdownText(0), L["now"], "0")
end)
