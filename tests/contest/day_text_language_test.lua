-- Contest/Schedule.lua (spec 025, review 2026-12-11): the weekday and the 12 hour marks are the addon's texts in its
-- language (ns.L), never the client's globals, which follow the client's language.

CLIENT_LOCALE = "deDE"
set_realm_clock(realm_epoch(2026, 12, 12, 10, 0))
load_addon()
local Contest = ns.Contest
local _, german = load_translation("deDE")
local START = realm_epoch(2026, 12, 13, 14, 0)

test("a German addon names the day in German", function()
    C_CVar.SetCVar("timeMgrUseMilitaryTime", "1")
    eq(Contest.DayText(START), german["Sunday"] .. " 14:00", "Sonntag")
end)

test("the 12 hour clock takes the translation's mark", function()
    C_CVar.SetCVar("timeMgrUseMilitaryTime", "0")
    eq(Contest.TimeText(START), german["%d:%02d PM"]:format(2, 0), "afternoon")
    C_CVar.SetCVar("timeMgrUseMilitaryTime", "1")
end)
