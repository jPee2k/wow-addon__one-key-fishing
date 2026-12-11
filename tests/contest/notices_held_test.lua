-- Contest/Notices.lua (spec 025, research R8): a notice due in an instance or a fight waits; after it, it comes with
-- the time left then, or is dropped when its contest started or ended meanwhile.

fishing_rank = 150
set_realm_clock(realm_epoch(2026, 12, 12, 10, 0))
load_addon()
local L = ns.L

local notices = {}
ns.On("CONTEST_NOTICE", function(text, kind) table.insert(notices, { text = text, kind = kind }) end)

local function to(day, hour, minute)
    set_realm_clock(realm_epoch(2026, 12, day, hour, minute))
    notices = {}
    ns.Contest.Check()
end

test("a threshold due in an instance waits and comes with the time left after it", function()
    in_instance = true
    to(13, 13, 0)
    eq(#notices, 0, "held in the instance")
    set_realm_clock(realm_epoch(2026, 12, 13, 13, 20))
    in_instance = nil
    fire("PLAYER_ENTERING_WORLD", false, false)
    eq(#notices, 1, "it comes out of the instance")
    eq(notices[1].text, L["Stranglethorn Fishing Extravaganza %s"]:format(L["in %d min"]:format(40)), "40 min left")
end)

test("a threshold due in a fight waits for its end", function()
    in_combat = true
    to(13, 13, 30)
    eq(#notices, 0, "held in the fight")
    in_combat = false
    fire("PLAYER_REGEN_ENABLED")
    eq(#notices, 1, "after the fight")
end)

test("a threshold whose contest started meanwhile is dropped; the start comes instead", function()
    in_instance = true
    to(13, 13, 56)
    set_realm_clock(realm_epoch(2026, 12, 13, 14, 10))
    in_instance = nil
    notices = {}
    fire("PLAYER_ENTERING_WORLD", false, false)
    eq(#notices, 1, "one notice")
    eq(notices[1].text, L["The Extravaganza has begun"], "the start, not the 5 minute one")
    to(13, 14, 20)
    eq(#notices, 0, "the dropped one never comes")
end)

test("a start held past 16:00 is dropped", function()
    in_combat = true
    to(20, 14, 0)
    set_realm_clock(realm_epoch(2026, 12, 20, 16, 2))
    in_combat = false
    notices = {}
    fire("PLAYER_REGEN_ENABLED")
    eq(#notices, 1, "only the end")
    local turnInEnd = realm_epoch(2026, 12, 20, 17, 0)
    eq(notices[1].text, L["The schools are gone; Riggle Bassbait takes fish until %s"]:format(
        ns.Contest.TimeText(turnInEnd)), "the end notice")
end)

test("the own toasts (40, a rare fish, the win) are not held", function()
    in_combat = true
    set_realm_clock(realm_epoch(2026, 12, 27, 14, 30))
    notices = {}
    ns.charDB.contest.won = nil
    fire("QUEST_TURNED_IN", ns.GameData.Extravaganza.QUEST, 0, 0)
    eq(#notices, 1, "the win in a fight")
    in_combat = false
end)
