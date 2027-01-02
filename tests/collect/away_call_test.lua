-- The reminder's calls (specs/045-collection-mode, data-model.md "States of an absence"): when they come, when they do
-- not, and what a call is made of. The tests share one login, in order.

local CALL = 8960
local KNOWN = "the game logs you out in about 5 minutes"
local UNKNOWN = "the game may log you out soon"
local COUNTDOWN = "The game is logging you out for inactivity."

local flashes = 0
function FlashClientIcon()
    flashes = flashes + 1
end
OneKeyFishingDB = { shareNotice = true, settings = { shareDB = true } }
load_addon_with_collect()

local Collect = ns.Collect

local function Mark(on, event)
    player_away = on
    if event ~= false then
        fire("PLAYER_FLAGS_CHANGED", "player")
    end
end

-- A mode just started, the character here, nothing counted.
local function Fresh()
    Collect.Stop()
    Mark(false)
    advance(60)
    Collect.Start(720)
    flashes, sound_kits, chat = 0, {}, {}
end

local function Reminders()
    return OneKeyFishingDB.collect.reminders
end

local function Events()
    local events = {}
    for _, entry in ipairs(OneKeyFishingDB.collect.log) do
        table.insert(events, entry.e)
    end
    return table.concat(events, " ")
end

test("a call 20 minutes after the mark, once for the absence", function()
    Fresh()
    Mark(true)
    advance(20 * 60 - 1)
    eq(flashes, 0)
    advance(11) -- the check comes every 10 seconds
    eq(flashes, 1)
    assert(chat_contains(KNOWN))
    eq(Reminders(), 1)
    advance(60 * 60)
    eq(flashes, 1)
end)

test("a call is a flash, three rings 1.5 s apart and a chat line", function()
    Fresh()
    fire("PLAYER_CAMPING")
    eq(flashes, 1)
    eq(chat_count(COUNTDOWN), 1)
    same(sound_kits, { CALL })
    advance(1.5)
    eq(#sound_kits, 2)
    advance(1.5)
    same(sound_kits, { CALL, CALL, CALL })
    advance(5)
    eq(#sound_kits, 3)
end)

test("none when the mark went before; a new mark starts its own 20 minutes", function()
    Fresh()
    Mark(true)
    advance(19 * 60)
    Mark(false)
    advance(60)
    Mark(true)
    advance(19 * 60)
    eq(flashes, 0)
    advance(70)
    eq(flashes, 1)
end)

test("another character's mark changes nothing", function()
    Fresh()
    local own = UnitIsAFK
    function UnitIsAFK(unit)
        return unit ~= "player"
    end
    local log = #OneKeyFishingDB.collect.log
    fire("PLAYER_FLAGS_CHANGED", "target")
    fire("PLAYER_FLAGS_CHANGED", "player") -- another flag of the own character (PvP)
    advance(30 * 60)
    UnitIsAFK = own
    eq(flashes, 0)
    eq(#OneKeyFishingDB.collect.log, log)
end)

test("a call at the game's countdown, and 25 minutes later when the mark stays", function()
    Fresh()
    Mark(true)
    advance(20 * 60 + 10)
    advance(5 * 60 - 10)
    fire("PLAYER_CAMPING")
    eq(flashes, 2)
    advance(25 * 60 - 1)
    eq(flashes, 2)
    chat = {}
    advance(11)
    eq(flashes, 3)
    assert(chat_contains(UNKNOWN), "the time left is not known")
    eq(Reminders(), 3)
end)

test("the countdown calls also when the mark was not noticed; the next check finds the character back", function()
    Fresh()
    OneKeyFishingDB.collect.log = {}
    fire("PLAYER_CAMPING")
    eq(flashes, 1)
    eq(OneKeyFishingDB.collect.away, true)
    advance(10)
    eq(Events(), "countdown reminder back")
    advance(26 * 60)
    eq(flashes, 1)
end)

test("no call for a logout or an exit the player asked for", function()
    for _, name in ipairs({ "Logout", "Quit" }) do
        Fresh()
        _G[name]()
        advance(5)
        fire("PLAYER_CAMPING")
        eq(flashes, 0, name)
        advance(26)
        fire("PLAYER_CAMPING")
        eq(flashes, 1, name .. ": a later countdown is the game's")
    end
end)

test("a mark the check finds calls a minute later, without a number", function()
    Fresh()
    Mark(true, false)
    advance(60)
    eq(flashes, 0)
    advance(20)
    eq(flashes, 1)
    assert(chat_contains(UNKNOWN) and not chat_contains(KNOWN))
    Mark(false, false)
    advance(10)
    eq(OneKeyFishingDB.collect.away, nil, "the check also finds the end")
end)

test("turned on while away: a minute later, not at once; a new end while away changes nothing", function()
    Collect.Stop()
    Mark(true)
    advance(30 * 60)
    flashes, chat = 0, {}
    Collect.Start(720)
    advance(50)
    eq(flashes, 0)
    advance(20)
    eq(flashes, 1)
    assert(chat_contains(UNKNOWN))
    Collect.Start(720)
    advance(120)
    eq(flashes, 1)
end)

test("a mark the game keeps secret (a boss fight) changes nothing until it can be read again", function()
    Fresh()
    Mark(true)
    player_away = false
    secret_values[false] = true
    fire("PLAYER_FLAGS_CHANGED", "player")
    advance(20)
    secret_values[false] = nil
    assert(not Events():find("back$"), Events())
    advance(10)
    assert(Events():find("away back$"), Events())
end)

test("the mode's end ends the absence; off, no call comes", function()
    Fresh()
    Mark(true)
    advance(60)
    Collect.Stop()
    eq(OneKeyFishingDB.collect.away, nil)
    eq(OneKeyFishingDB.collect.nextCall, nil)
    Mark(false)
    Mark(true)
    advance(30 * 60)
    fire("PLAYER_CAMPING")
    eq(flashes, 0)
end)

local function Reload()
    fire("PLAYER_LOGOUT")
    forget_addon()
    login_with(OneKeyFishingDB, OneKeyFishingCharDB, false, true, true)
    Collect = ns.Collect
end

test("a /reload keeps the time of the call and its text; a loading screen changes nothing", function()
    for _, case in ipairs({ { true, KNOWN, 20 * 60 }, { false, UNKNOWN, 60 } }) do
        Fresh()
        Mark(true, case[1])
        advance(20) -- the check has found an unseen mark by now
        Reload()
        enter_world(false, false)
        flashes, chat = 0, {}
        advance(case[3] - 60)
        eq(flashes, 0, case[2])
        advance(60)
        eq(flashes, 1, case[2])
        assert(chat_contains(case[2]))
        Reload()
        flashes = 0
        advance(22 * 60)
        eq(flashes, 0, "a call that came does not come again")
    end
end)

test("a login forgets the absence", function()
    Fresh()
    Mark(true)
    fire("PLAYER_LOGOUT")
    forget_addon()
    login_with(OneKeyFishingDB, OneKeyFishingCharDB, true, false, true)
    Collect = ns.Collect
    for _, field in ipairs({ "away", "nextCall", "known" }) do
        eq(OneKeyFishingDB.collect[field], nil, field)
    end
end)

test("without the flash, or with the sound refused, the chat line comes", function()
    Fresh()
    with({ { _G, "FlashClientIcon", nil }, { _G, "sound_play_result", false } }, function()
        fire("PLAYER_CAMPING")
        advance(8)
    end)
    eq(flashes, 0)
    assert(chat_contains(COUNTDOWN))
end)

test("the test call: 10 seconds later, not counted, only with the mode on, dropped when it ends meanwhile", function()
    local function Alarm()
        SlashCmdList.ONEKEYFISHING("collect alarm")
    end
    Fresh()
    Alarm()
    advance(9)
    eq(flashes, 0)
    advance(1)
    eq(flashes, 1)
    assert(chat_contains("This is a test of the reminder."))
    eq(Reminders(), 0)
    Alarm()
    Collect.Stop()
    Collect.Start(720) -- another collection: the test belonged to the one before
    advance(20)
    eq(flashes, 1)
    Collect.Stop()
    chat = {}
    Alarm()
    advance(20)
    eq(flashes, 1)
    assert(chat_contains("Turn on collection mode first."))
end)

test("the reminders are in the state and in the end's line", function()
    Fresh()
    fire("PLAYER_CAMPING")
    assert(Collect.StatusText():find("reminders: 1.", 1, true))
    Collect.Stop()
    assert(chat_contains("New records: 0, reminders: 1."))
end)
