-- Contest/Notices.lua (spec 025, research R5, R7): the notices 1 day, 1 hour, 30 and 5 minutes before the start, each
-- once per account and contest, a missed one never caught up; a toast and a chat line with the window's link; only
-- on a character with Fishing and the switches on.

fishing_rank = 150
set_realm_clock(realm_epoch(2026, 12, 12, 10, 0)) -- Saturday 10:00: no threshold due yet
load_addon()
local L = ns.L

local notices = {}
local function listen()
    ns.On("CONTEST_NOTICE", function(text, kind, sound)
        table.insert(notices, { text = text, kind = kind, sound = sound })
    end)
end
listen()

local function to(month, day, hour, minute)
    local year = month < 12 and 2027 or 2026
    set_realm_clock(realm_epoch(year, month, day, hour, minute))
    notices, chat = {}, {}
    ns.Contest.Check()
end

local function last()
    return notices[#notices]
end

local function countdown(text)
    return L["Stranglethorn Fishing Extravaganza %s"]:format(text)
end

test("Saturday 14:00: the 1 day notice, a toast and a chat line with the link", function()
    to(12, 12, 14, 0)
    eq(#notices, 1, "one notice")
    eq(last().text, countdown(L["in %d d"]:format(1)), "in 1 d")
    eq(last().kind, "default", "default kind")
    eq(#chat, 1, "one chat line")
    eq(chat[1]:find(last().text, 1, true) ~= nil, true, "the chat line says it")
    eq(chat[1]:find("|Haddon:OneKeyFishing:event|h[" .. L["Extravaganza"] .. "]|h", 1, true) ~= nil, true,
        "the window's link")
end)

test("each threshold once: a second check, a /reload and another character give nothing", function()
    to(12, 12, 14, 5)
    eq(#notices, 0, "not again")
    local db, charDB = OneKeyFishingDB, OneKeyFishingCharDB
    login_with(db, charDB, false, true)
    listen()
    advance(5)
    to(12, 12, 14, 10)
    eq(#notices, 0, "not after a reload")
    login_with(db, nil, true, false) -- another character of the account
    listen()
    advance(5)
    to(12, 12, 14, 15)
    eq(#notices, 0, "not on another character")
end)

test("Sunday 13:00, 13:30, 13:55: one each; the 5 minute one is a warning", function()
    to(12, 13, 13, 0)
    eq(last().text, countdown(L["in %d h"]:format(1)), "1 h")
    to(12, 13, 13, 30)
    eq(last().text, countdown(L["in %d min"]:format(30)), "30 min")
    to(12, 13, 13, 55)
    eq(last().text, countdown(L["in %d min"]:format(5)), "5 min")
    eq(last().kind, "warning", "red")
    to(12, 13, 13, 57)
    eq(#notices, 0, "nothing more before the start")
end)

test("a login after one threshold and before the next: one notice with the time left, none caught up", function()
    to(12, 20, 11, 0) -- Sunday 11:00: d1 passed, h1 not yet
    eq(#notices, 1, "one notice")
    eq(last().text, countdown(L["in %d h"]:format(3)), "in 3 h")
    to(12, 20, 11, 30)
    eq(#notices, 0, "d1 not caught up")
    to(12, 20, 13, 0)
    eq(last().text, countdown(L["in %d h"]:format(1)), "the 1 hour one at 13:00")
end)

test("the ticker brings the next threshold without an event", function()
    to(12, 27, 13, 29) -- the nearest due one shows at once
    notices = {}
    advance(90)
    eq(#notices, 1, "the 30 minute one came by itself")
    eq(last().text, countdown(L["in %d min"]:format(30)), "30 min")
end)

test("nothing on a character without Fishing, with the main switch or the row off", function()
    local settings = ns.db.settings
    with({ { _G, "fishing_rank", nil } }, function()
        to(1, 2, 14, 0) -- Saturday 2 January 2027: d1 due
        eq(#notices, 0, "no Fishing")
    end)
    settings.contestHelper = false
    to(1, 2, 14, 1)
    eq(#notices, 0, "main switch off")
    settings.contestHelper, settings.contestBefore = true, false
    to(1, 2, 14, 2)
    eq(#notices, 0, "the row off")
    settings.contestBefore = true
    to(1, 2, 14, 3)
    eq(#notices, 1, "on again: the due one comes")
end)
