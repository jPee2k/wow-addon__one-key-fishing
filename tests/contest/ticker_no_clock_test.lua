-- Contest/Notices.lua (spec 025, review 2026-12-11): a check that finds no realm clock asks again soon, so the notices'
-- ticker never stops for the session when the clock answers only after the login.

fishing_rank = 150
local notices = {}
load_addon(function()
    ns.On("CONTEST_NOTICE", function(text) table.insert(notices, text) end)
end)
local L = ns.L

test("no clock at the login's check: the start notice comes once the clock answers", function()
    advance(5) -- the login's check: no clock
    eq(#notices, 0, "nothing without a clock")
    set_realm_clock(realm_epoch(2026, 12, 13, 14, 10))
    advance(16)
    eq(notices[1], L["The Extravaganza has begun"], "the ticker went on")
end)
