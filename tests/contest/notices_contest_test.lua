-- Contest/Notices.lua (spec 025, research R6, R8): the notices during the contest: the start (also at a login during
-- it), the first winner (a yell of Riggle Bassbait, NPC 15077, from 5 minutes after the start), the end with the
-- turn-in time; contestDuring silences them, the winners heard still count.

fishing_rank = 150
set_realm_clock(realm_epoch(2026, 12, 13, 14, 10)) -- a login during the contest
local notices, changed = {}, {}
load_addon(function() -- listening from the login on
    ns.On("CONTEST_NOTICE", function(text, kind, sound) table.insert(notices, { text = text, kind = kind }) end)
    ns.On("CONTEST_CHANGED", function(what) table.insert(changed, what) end)
end)
local L = ns.L
local Contest = ns.Contest
local RIGGLE = "Creature-0-1-2-3-15077-0000AB12CD"
local JANG = "Creature-0-1-2-3-15078-0000AB12CE"

local function to(day, hour, minute)
    set_realm_clock(realm_epoch(2026, 12, day, hour, minute))
    notices = {}
    Contest.Check()
end

local function winners()
    return ns.charDB.contest.winners
end

test("a login during the contest gives the start, once, after the login's wait (review 2026-12-11)", function()
    eq(#notices, 0, "nothing at the loading screen: the calendar is read first")
    advance(5) -- the login's check
    eq(#notices, 1, "one notice")
    eq(notices[1].text, L["The Extravaganza has begun"], "the start")
    eq(notices[1].kind, "default", "default kind")
    to(13, 14, 11)
    eq(#notices, 0, "once")
end)

test("the first winner: a yell of Riggle after start + 5 minutes, once per contest", function()
    to(13, 14, 12)
    notices = {}
    yell("the first winner", RIGGLE)
    eq(#notices, 1, "one notice")
    eq(notices[1].text, L["The first winner is announced"], "the first winner")
    eq(notices[1].kind, "warning", "red")
    eq(winners(), 1, "counted")
    notices = {}
    yell("the second winner", RIGGLE)
    eq(#notices, 0, "once per contest")
    eq(winners(), 2, "the second counted")
    eq(changed[#changed], "progress", "the views hear of it")
end)

test("yells that are not a winner's count nothing", function()
    local before = winners()
    yell("Jang", JANG)
    with({ { secret_values, RIGGLE, true } }, function()
        yell("secret", RIGGLE)
    end)
    yell("no GUID", nil)
    yell("a game object with the same number", "GameObject-0-1-2-3-15077-0000AB12CD")
    eq(winners(), before, "nothing counted")
    to(20, 14, 3) -- next week's contest, in its first 5 minutes
    yell("the start's yell", RIGGLE)
    eq(winners(), 0, "the start's yell is no winner")
    to(20, 13, 0)
    yell("before the contest", RIGGLE)
    eq(winners(), 0, "nothing before the contest")
end)

test("a yell in the contest's last minute is the end's, no winner (review 2026-12-11)", function()
    to(20, 15, 59)
    local before = winners()
    yell("the end's yell, a moment early", RIGGLE)
    eq(winners(), before, "no winner")
end)

test("the end at 16:00 names the turn-in end", function()
    to(20, 16, 0)
    local text = L["The schools are gone; Riggle Bassbait takes fish until %s"]:format(
        Contest.TimeText(realm_epoch(2026, 12, 20, 17, 0)))
    eq(notices[#notices].text, text, "the end")
end)

test("contestDuring off silences the three; the winners still count", function()
    ns.db.settings.contestDuring = false
    local function at(hour, minute) -- Sunday 3 January 2027
        set_realm_clock(realm_epoch(2027, 1, 3, hour, minute))
        ns.Contest.Check()
    end
    notices = {}
    at(14, 0)
    at(14, 10)
    yell("a winner", RIGGLE)
    at(16, 0)
    eq(#notices, 0, "no start, no first winner, no end")
    eq(winners(), 1, "the winner counted")
    ns.db.settings.contestDuring = true
end)

test("an end held by a fight until 16:06, or missed at a login at 16:30, is marked shown without a toast", function()
    in_combat = true
    to(27, 15, 59)
    set_realm_clock(realm_epoch(2026, 12, 27, 16, 6))
    in_combat = false
    notices = {}
    fire("PLAYER_REGEN_ENABLED")
    eq(#notices, 0, "too late after the fight")
    eq(ns.db.contest.Realm.shown["end"], true, "marked shown")
    local db, charDB = OneKeyFishingDB, OneKeyFishingCharDB
    db.contest = {}
    set_realm_clock(realm_epoch(2026, 12, 27, 16, 30))
    login_with(db, charDB, true, false)
    ns.On("CONTEST_NOTICE", function(text) table.insert(notices, { text = text }) end)
    notices = {}
    advance(5)
    eq(#notices, 0, "nothing at a login in the turn-in hour")
end)
