-- Mode: collection mode's state (specs/045-collection-mode). For a set time the exchange leaves out no player heard
-- whose data differs, starts sessions 25 s apart, offers only the own record and may send 200 KB an hour
-- (Share.SetSessionRules); every other limit of the exchange stays. The command, the lines of /okf share and /okf debug
-- are here too; the call before the game's logout is in Reminder.lua, the page and the menu entry in Page.lua.
local _, ns = ...
local L = ns.L
local Collect = ns.Collect -- made by Collect/Locales/enUS.lua

-- Shared with Reminder.lua only: State, Get, Log, and what Reminder.lua sets: OnStart(how), OnStop(), OnCheck(),
-- Test().
local P = {}
Collect.private = P

local RULES = { gap = 25, strangerChance = 1, offerOthers = false, budget = 200 * 1024 }
local DEFAULT_MINUTES, MIN_MINUTES, MAX_MINUTES = 120, 30, 12 * 60
local CHECK_EVERY = 10 -- seconds, while the mode is on
local LOG_SIZE = 40

---------------------------------------------------------------------------
-- The saved state (OneKeyFishingDB.collect): made at the first start or change of the length, never sent
---------------------------------------------------------------------------
function P.State()
    if type(ns.db.collect) ~= "table" then
        ns.db.collect = {}
    end
    return ns.db.collect
end

-- A saved value, nil when there is none or its type is wrong; makes nothing.
function P.Get(field, kind)
    local state = ns.db.collect
    local value = type(state) == "table" and state[field]
    if type(value) == kind then
        return value
    end
end

local function Records()
    return ns.Share.GetStatus().records
end

-- An event of the mode: the time and the records held, no names.
function P.Log(event)
    local state = P.State()
    if type(state.log) ~= "table" then
        state.log = {}
    end
    table.insert(state.log, { t = time(), e = event, r = Records() })
    while #state.log > LOG_SIZE do
        table.remove(state.log, 1)
    end
end

-- The log as English lines, the newest last.
local function LogLines()
    local lines = {}
    for _, entry in ipairs(P.Get("log", "table") or {}) do
        if type(entry) == "table" and type(entry.t) == "number" and type(entry.r) == "number" then
            table.insert(lines, ("%s %s, records %d"):format(date("%Y-%m-%d %H:%M:%S", entry.t), tostring(entry.e),
                entry.r))
        end
    end
    return lines
end

---------------------------------------------------------------------------
-- What the page, the menu and the reports read
---------------------------------------------------------------------------
function Collect.IsActive()
    local endsAt = P.Get("endsAt", "number")
    return endsAt ~= nil and GetTime() < endsAt
end

function Collect.Remaining()
    return Collect.IsActive() and P.Get("endsAt", "number") - GetTime() or 0
end

local function Clamp(minutes)
    return math.floor(math.max(MIN_MINUTES, math.min(MAX_MINUTES, minutes)))
end

function Collect.Minutes()
    return Clamp(P.Get("minutes", "number") or DEFAULT_MINUTES)
end

function Collect.TimeText(seconds)
    local minutes = math.ceil(seconds / 60)
    return L["%d h %02d min"]:format(math.floor(minutes / 60), minutes % 60)
end

-- The records gained and the reminders since the start.
local function Counts()
    local start = P.Get("startRecords", "number")
    return start and math.max(0, Records() - start) or 0, P.Get("reminders", "number") or 0
end

function Collect.StatusText()
    if not Collect.IsActive() then
        return L["Off."]
    end
    return L["On, %s left. New records: %d, reminders: %d."]:format(Collect.TimeText(Collect.Remaining()), Counts())
end

---------------------------------------------------------------------------
-- Start and end
---------------------------------------------------------------------------
local function Changed()
    ns.Fire("SETTINGS_CHANGED", "collect")
end

local function EndText(reason)
    if reason == "time" then
        return L["Collection mode has ended: its time is over. New records: %d, reminders: %d."]
    elseif reason == "sharing" then
        return L["Collection mode has ended: sharing was turned off. New records: %d, reminders: %d."]
    end
    return L["Collection mode is off. New records: %d, reminders: %d."]
end

-- reason: "time", "sharing" or nil (the player).
function Collect.Stop(reason)
    if not P.Get("endsAt", "number") then
        return
    end
    P.State().endsAt = nil
    ns.Share.ResetSessionRules()
    if P.OnStop then
        P.OnStop()
    end
    P.Log("end")
    ns.Print(EndText(reason):format(Counts()))
    Changed()
end

-- The check: one timer, armed again only while the mode is on.
local armed = false
local Check

local function Arm()
    if not armed then
        armed = true
        C_Timer.After(math.min(CHECK_EVERY, Collect.Remaining()), Check)
    end
end

function Check()
    armed = false
    if Collect.IsActive() then
        Arm() -- first: an error in OnCheck must not keep the mode from ending
        if P.OnCheck then
            P.OnCheck()
        end
    else
        Collect.Stop("time") -- nothing when the player ended it
    end
end

-- Turns the mode on for `minutes` (nil: the saved length); a running mode gets a new end and keeps its counts.
-- Returns false while sharing is off.
function Collect.Start(minutes)
    if not ns.Share.IsEnabled() then
        ns.Print(L["Turn on the shared database first."])
        return false
    end
    local state = P.State()
    if minutes then
        state.minutes = Clamp(minutes)
    end
    local running = Collect.IsActive()
    if not running then
        state.startRecords, state.reminders = Records(), 0
    end
    local length = Collect.Minutes() * 60
    state.endsAt = GetTime() + length
    ns.Share.SetSessionRules(RULES)
    Arm() -- before the rest: an error there must not leave the raised rules without an end
    P.Log("start")
    if P.OnStart then
        P.OnStart(running and "again" or "new")
    end
    ns.Print(L["Collection mode is on for %s."]:format(Collect.TimeText(length)))
    Changed()
    return true
end

function Collect.Toggle()
    if Collect.IsActive() then
        Collect.Stop()
    else
        Collect.Start()
    end
end

-- The length of the next start; a running mode keeps its end.
function Collect.SetMinutes(minutes)
    P.State().minutes = Clamp(minutes)
    Changed()
end

ns.On("SETTINGS_CHANGED", function(key)
    if key == "shareDB" and not ns.Share.IsEnabled() then
        Collect.Stop("sharing")
    end
end)

-- A login ends the mode without a word, a /reload goes on with the time left; a loading screen changes nothing.
ns.RegisterEvent("PLAYER_ENTERING_WORLD", function(_, isInitialLogin, isReloadingUi)
    if not P.Get("endsAt", "number") then
        return
    end
    if isInitialLogin then
        local state = P.State()
        state.endsAt, state.startRecords, state.reminders = nil, nil, nil
    elseif isReloadingUi then
        if not Collect.IsActive() then
            Collect.Stop("time")
        elseif not ns.Share.IsEnabled() then
            Collect.Stop("sharing")
        else
            ns.Share.SetSessionRules(RULES)
            Arm()
            if P.OnStart then
                P.OnStart("reload")
            end
        end
    end
end)

ns.RegisterEvent("PLAYER_LOGOUT", function() -- also a /reload
    if Collect.IsActive() then
        P.Log("exit")
    end
end)

---------------------------------------------------------------------------
-- /okf collect, /okf share, /okf debug
---------------------------------------------------------------------------
local function PrintStatus()
    ns.Print(L["Collection mode: %s"]:format(Collect.StatusText()))
end

local function Run(rest)
    local word = strtrim(rest or ""):lower()
    if word == "" then
        Collect.Toggle()
    elseif word:find("^%d+$") then
        Collect.Start(tonumber(word))
    elseif word == "stop" then
        if Collect.IsActive() then
            Collect.Stop()
        else
            PrintStatus()
        end
    elseif word == "alarm" and P.Test then
        P.Test()
    elseif word == "log" then
        local lines = LogLines()
        ns.Print(#lines > 0 and "Collection mode, log:" or "Collection mode: the log is empty.")
        for _, line in ipairs(lines) do
            DEFAULT_CHAT_FRAME:AddMessage("  " .. line)
        end
    else
        ns.Print("/okf collect turns collection mode on or off; also: collect <minutes>, stop, alarm, log.")
    end
end

-- In its sorted place among the addon's commands.
local place = 1
while ns.COMMANDS[place] and ns.COMMANDS[place].name < "collect" do
    place = place + 1
end
table.insert(ns.COMMANDS, place, { name = "collect", description = "turn collection mode on or off (optionally for " ..
    "some minutes); \"stop\", \"alarm\" (a test of the reminder), \"log\"", run = Run })

ns.Share.AddStatusLine(function()
    return L["Collection mode: %s"]:format(Collect.StatusText())
end)

ns.Debug.AddSection("Collection mode", function(add)
    if Collect.IsActive() then
        local records, reminders = Counts()
        add("on, %d s left, new records %d, reminders %d", math.floor(Collect.Remaining()), records, reminders)
    else
        add("off")
    end
    local rules = ns.Share.SessionRules()
    add("length %d min, gap between sessions %d s, budget %d bytes an hour", Collect.Minutes(), rules.gap, rules.budget)
    add("held sound settings: background %s", P.Get("background", "string") or "none")
    for name, value in pairs(P.Get("loud", "table") or {}) do
        add("held sound settings: %s %s", tostring(name), tostring(value))
    end
    for _, line in ipairs(LogLines()) do
        add("log: %s", line)
    end
end)
