-- Collection mode's state (specs/045-collection-mode, contracts/collect.md): start, end, a /reload, a login, the
-- command, the lines of /okf share and /okf debug, the log. The tests share one login, in order.

OneKeyFishingDB = { shareNotice = true, settings = { shareDB = true } }
load_addon_with_collect()

local Collect, Share = ns.Collect, ns.Share

local function Command(rest)
    SlashCmdList.ONEKEYFISHING("collect" .. (rest and " " .. rest or ""))
end

-- The records held, set for one body.
local function WithRecords(count, fn)
    local getStatus = Share.GetStatus
    return with({ { Share, "GetStatus", function()
        local status = getStatus()
        status.records = type(count) == "table" and count[1] or count
        return status
    end } }, fn)
end

local function Events()
    local events = {}
    for _, entry in ipairs(OneKeyFishingDB.collect.log) do
        table.insert(events, entry.e)
    end
    return table.concat(events, " ")
end

test("off at first, with the ordinary rules and nothing saved", function()
    eq(Collect.IsActive(), false)
    eq(Collect.Remaining(), 0)
    eq(Collect.Minutes(), 120)
    eq(Collect.StatusText(), "Off.")
    eq(Share.SessionRules().gap, 120)
    eq(OneKeyFishingDB.collect, nil, "nothing is saved before the first use")
end)

test("on sets the session rules, off resets them", function()
    chat = {}
    eq(Collect.Start(), true)
    same(Share.SessionRules(), { gap = 25, strangerChance = 1, offerOthers = false, budget = 204800 }, "on")
    eq(ns.Comm.GetBudget(), 204800, "the transport's budget")
    eq(Collect.Remaining(), 7200)
    assert(chat_contains("Collection mode is on for 2 h 00 min."))
    Collect.Stop()
    same(Share.SessionRules(), { gap = 120, offerOthers = true, budget = 51200 }, "off")
    eq(ns.Comm.GetBudget(), 51200, "and the ordinary one back")
    eq(Collect.IsActive(), false)
end)

test("each end has its own line with the counts", function()
    local held = { 10 }
    WithRecords(held, function()
        for _, case in ipairs({
            { "Collection mode is off. New records: 7, reminders: 0.", function() Collect.Stop() end },
            { "Collection mode has ended: its time is over. New records: 7, reminders: 0.",
                function() advance(30 * 60) end },
            { "Collection mode has ended: sharing was turned off. New records: 7, reminders: 0.",
                function() Share.SetEnabled(false) end }, -- at once: no check in between
        }) do
            held[1] = 10
            Collect.Start(30)
            held[1] = 17
            chat = {}
            case[2]()
            assert(chat_contains(case[1]), case[1] .. " in " .. table.concat(chat, "\n"))
            eq(Collect.IsActive(), false)
            eq(Share.SessionRules().gap, 120)
            eq(ns.Comm.GetBudget(), 51200)
            Share.SetEnabled(true)
        end
        chat = {}
        Collect.Stop()
        eq(#chat, 0, "a second end says nothing")
    end)
end)

test("the time ends the mode to the second", function()
    Collect.Start(30)
    advance(30 * 60 - 1)
    eq(Collect.IsActive(), true)
    eq(Share.SessionRules().gap, 25)
    advance(1)
    eq(Share.SessionRules().gap, 120)
end)

test("refused while sharing is off", function()
    Share.SetEnabled(false)
    chat = {}
    eq(Collect.Start(), false)
    eq(Collect.IsActive(), false)
    eq(Share.SessionRules().gap, 120)
    assert(chat_contains("Turn on the shared database first."))
    Share.SetEnabled(true)
end)

test("a start while on gives a new end and keeps the counts", function()
    local held = { 10 }
    WithRecords(held, function()
        Collect.Start(60)
        advance(50 * 60)
        held[1] = 15
        Collect.Start(90)
        eq(Collect.Remaining(), 90 * 60)
        eq(Collect.StatusText(), "On, 1 h 30 min left. New records: 5, reminders: 0.")
        advance(89 * 60)
        eq(Collect.IsActive(), true)
        Collect.SetMinutes(30)
        eq(Collect.Remaining(), 60, "a new length does not move a running end")
        Collect.Stop()
    end)
end)

test("lengths from 30 to 720 minutes", function()
    for given, length in pairs({ [0] = 30, [29] = 30, [31] = 31, [720] = 720, [99999] = 720, [math.huge] = 720 }) do
        Collect.SetMinutes(given)
        eq(Collect.Minutes(), length)
    end
    Collect.SetMinutes(120)
end)

test("the command: on and off, minutes, stop, log, another word", function()
    Command()
    eq(Collect.IsActive(), true)
    Command()
    eq(Collect.IsActive(), false)
    Command("90")
    eq(Collect.Remaining(), 90 * 60)
    Command("STOP")
    eq(Collect.IsActive(), false)
    chat = {}
    Command("stop")
    eq(Collect.IsActive(), false)
    assert(chat_contains("Collection mode: Off."))
    chat = {}
    Command("log")
    assert(chat_contains(" start, records ") and chat_contains(" end, records "), table.concat(chat, "\n"))
    for _, word in ipairs({ "nonsense", "90 minutes" }) do
        chat = {}
        Command(word)
        eq(#chat, 1)
        assert(chat_contains("collect <minutes>, stop, alarm, log"))
        eq(Collect.IsActive(), false)
    end
end)

test("the command has its sorted place", function()
    local names = {}
    for _, command in ipairs(ns.COMMANDS) do
        table.insert(names, command.name)
    end
    local sorted = { unpack(names) }
    table.sort(sorted)
    same(names, sorted)
end)

test("/okf share names the mode, /okf debug has its section", function()
    local function Shown()
        chat = {}
        Share.PrintStatus()
        return chat_count("Collection mode: On, 1 h 00 min left."), chat_count("Collection mode: Off.")
    end
    same({ Shown() }, { 0, 1 })
    Collect.Start(60)
    same({ Shown() }, { 1, 0 })
    local _, report = ns.Debug.Report()
    assert(report:find("-- Collection mode --", 1, true))
    assert(report:find("on, 3600 s left", 1, true))
    assert(report:find("length 60 min, gap between sessions 25 s, budget 204800 bytes an hour", 1, true))
    assert(report:find("log: [%d%- :]+ start, records %d"))
    Collect.Stop()
    _, report = ns.Debug.Report()
    assert(report:find("gap between sessions 120 s, budget 51200 bytes an hour", 1, true))
end)

test("the log keeps the last 40 events: the time, the event, the records, nothing else", function()
    for _ = 1, 25 do
        Collect.Start(30)
        Collect.Stop()
    end
    local log = OneKeyFishingDB.collect.log
    eq(#log, 40)
    eq(log[40].e, "end")
    for _, entry in ipairs(log) do
        for key, value in pairs(entry) do
            eq(type(value), ({ t = "number", e = "string", r = "number" })[key], key)
        end
    end
end)

-- Another login of the same account: what the last session saved.
local function Again(isReload, collect)
    fire("PLAYER_LOGOUT")
    forget_addon()
    login_with(OneKeyFishingDB, OneKeyFishingCharDB, not isReload, isReload, collect ~= false)
    Collect, Share = ns.Collect, ns.Share
end

test("a /reload keeps the mode with its time left, its rules and its counts; a login ends it", function()
    OneKeyFishingDB.collect.log = nil
    Collect.Start(60)
    OneKeyFishingDB.collect.reminders = 2
    advance(600)
    Again(true)
    near(Collect.Remaining(), 50 * 60 - 1)
    eq(Share.SessionRules().gap, 25)
    eq(ns.Comm.GetBudget(), 204800, "raised again")
    eq(Collect.StatusText(), "On, 0 h 50 min left. New records: 0, reminders: 2.")
    eq(Events(), "start exit")
    enter_world(false, false) -- a loading screen
    eq(Collect.IsActive(), true)
    advance(50 * 60)
    eq(Collect.IsActive(), false, "it still ends by itself")
    Collect.Start(60)
    Again(false)
    eq(Collect.IsActive(), false)
    eq(Share.SessionRules().gap, 120)
    eq(ns.Comm.GetBudget(), 51200)
    eq(OneKeyFishingDB.collect.endsAt, nil)
    eq(OneKeyFishingDB.collect.startRecords, nil)
    eq(OneKeyFishingDB.collect.reminders, nil)
    eq(Collect.Minutes(), 60, "the length stays")
end)

test("a /reload after the time was over ends the mode with its line", function()
    Collect.Start(30)
    fire("PLAYER_LOGOUT")
    now = now + 31 * 60
    forget_addon()
    chat = {}
    login_with(OneKeyFishingDB, OneKeyFishingCharDB, false, true, true)
    Collect, Share = ns.Collect, ns.Share
    assert(chat_contains("its time is over"))
    eq(OneKeyFishingDB.collect.endsAt, nil)
end)

test("saved values of a wrong type count as missing", function()
    OneKeyFishingDB.collect = { minutes = "90", endsAt = true, startRecords = "x", reminders = {}, away = 1,
        nextCall = "soon", known = 3, background = 1, loud = "x", log = { "x", { t = "x", e = 1 }, {} } }
    Again(true)
    eq(Collect.IsActive(), false)
    eq(Collect.Minutes(), 120)
    chat = {}
    Command("log")
    assert(chat_contains("the log is empty"))
    ns.Debug.Report()
    Collect.Start()
    advance(60)
    eq(Collect.StatusText(), "On, 1 h 59 min left. New records: 0, reminders: 0.")
    Collect.Stop()
    OneKeyFishingDB.collect = "x"
    Again(false)
    eq(Collect.IsActive(), false)
    Collect.Start()
    Collect.Stop()
end)

test("an error in the reminder's start does not keep the mode from ending", function()
    advance(20) -- the check of the test before has run out: this start needs its own
    local onStart = Collect.private.OnStart
    Collect.private.OnStart = function() error("broken") end
    eq(pcall(Collect.Start, 30), false, "the error")
    Collect.private.OnStart = onStart
    eq(ns.Comm.GetBudget(), 204800, "the rules are set")
    advance(30 * 60)
    eq(Collect.IsActive(), false)
    eq(ns.Comm.GetBudget(), 51200, "and end with the time")
end)

test("the plain addon ignores the saved state: no command, no change", function()
    Collect.Start(60)
    fire("PLAYER_LOGOUT")
    local before = {}
    for key, value in pairs(OneKeyFishingDB.collect) do
        before[key] = value
    end
    forget_addon()
    ns.Collect = nil
    login_with(OneKeyFishingDB, OneKeyFishingCharDB, false, true)
    eq(ns.Collect, nil)
    eq(ns.Share.SessionRules().gap, 120)
    same(OneKeyFishingDB.collect, before)
    for _, command in ipairs(ns.COMMANDS) do
        assert(command.name ~= "collect")
    end
end)
