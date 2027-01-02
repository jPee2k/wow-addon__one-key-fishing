-- Contest/Schedule: the Stranglethorn Fishing Extravaganza's schedule (spec 025, research R2 to R4, R7, R9, R22): the
-- realm clock, the next contest and its phase, the game calendar's correction, the time texts as the player's clock
-- shows them, the switches and the contest's saved state. One module ns.Contest in four files (Schedule, Progress,
-- Notices, Map), sharing internals through Contest.private; layer 2 (docs/architecture/contest.md).
local _, ns = ...
local L = ns.L

local Contest = { private = {} }
ns.Contest = Contest
local private = Contest.private
local X = ns.GameData.Extravaganza

local DAY, HOUR = 86400, 3600
local DAY_FROM = 13 -- the hour the areas' "On contest day" opens on the contest's Sunday

-- Days since 1970-01-01 of a civil date and back (H. Hinnant's algorithms): realm wall times as if they were UTC,
-- without the client's time zone (Lua's os.time reads a date as local time).
local function DaysFromCivil(y, m, d)
    y = m <= 2 and y - 1 or y
    local era = math.floor(y / 400)
    local yoe = y - era * 400
    local doy = math.floor((153 * (m + (m > 2 and -3 or 9)) + 2) / 5) + d - 1
    local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
    return era * 146097 + doe - 719468
end

local function CivilFromDays(z)
    z = z + 719468
    local era = math.floor(z / 146097)
    local doe = z - era * 146097
    local yoe = math.floor((doe - math.floor(doe / 1460) + math.floor(doe / 36524) - math.floor(doe / 146096)) / 365)
    local doy = doe - (365 * yoe + math.floor(yoe / 4) - math.floor(yoe / 100))
    local mp = math.floor((5 * doy + 2) / 153)
    local d = doy - math.floor((153 * mp + 2) / 5) + 1
    local m = mp < 10 and mp + 3 or mp - 9
    return yoe + era * 400 + (m <= 2 and 1 or 0), m, d
end

-- A wall time { year, month, monthDay, hour, minute } in seconds as if UTC.
local function WallSeconds(t)
    return DaysFromCivil(t.year, t.month, t.monthDay) * DAY + (t.hour or 0) * HOUR + (t.minute or 0) * 60
end

-- Wall seconds -> { year, month, monthDay, weekday (1 = Sunday), hour, minute }.
local function WallTime(seconds)
    local days = math.floor(seconds / DAY)
    local year, month, day = CivilFromDays(days)
    local rest = seconds - days * DAY
    return { year = year, month = month, monthDay = day, weekday = (days + 4) % 7 + 1,
        hour = math.floor(rest / HOUR), minute = math.floor(rest % HOUR / 60) }
end

-- The server's epoch now and the realm's offset (its wall time minus the epoch), or nil when the game gives no clock.
-- The calendar time has no seconds and the two clocks need not turn the minute together: the offset is rounded to the
-- nearest quarter hour (every time zone is a multiple of it), so a skew of seconds never moves it.
local OFFSET_STEP = 900
local MAX_OFFSET = 14 * HOUR -- the time zones run from UTC-12 to UTC+14
local function Clock()
    local wall = C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime and C_DateAndTime.GetCurrentCalendarTime()
    local epoch = GetServerTime and GetServerTime()
    if type(wall) ~= "table" or type(epoch) ~= "number" or not (wall.year and wall.month and wall.monthDay) then
        return nil
    end
    local offset = math.floor((WallSeconds(wall) - epoch) / OFFSET_STEP + 0.5) * OFFSET_STEP
    if math.abs(offset) > MAX_OFFSET then
        return nil -- a placeholder time before the calendar has its data (year 0 at a login): no clock yet
    end
    return epoch, offset
end

-- The calendar's corrections: contest ID -> { start, stop } in the realm's wall time (seconds since 1970 as if the
-- realm were UTC) when the calendar lists holiday 301 that day: the offset in force is taken when the contest is read,
-- so a daylight saving change after the read moves them with the clock.
local readFor -- the contest ID the calendar was last read for
local corrections = {}
local lastCalendar = "not read"

-- The contest whose realm Sunday is `sundayDays` (days since 1970 of the wall time), with the calendar's correction.
-- Its ID is the scheduled start in the realm's wall time (seconds since 1970 as if the realm were UTC): the same
-- whatever the offset, so a daylight saving change on the contest's Sunday keeps its saved state.
local function ContestOn(sundayDays, offset)
    local s = X.SCHEDULE
    local id = sundayDays * DAY + s.hour * HOUR + s.minute * 60
    local start = id - offset
    local contest = { id = id, start = start, stop = start + s.hours * HOUR,
        dayFrom = sundayDays * DAY + DAY_FROM * HOUR - offset, fromCalendar = false, sunday = sundayDays }
    local fix = corrections[id]
    if fix then
        contest.start, contest.stop, contest.fromCalendar = fix.start - offset, fix.stop - offset, true
    end
    contest.turnInEnd = contest.stop + s.turnIn * HOUR
    return contest
end

-- VERIFY(V108): the contest runs 14:00 to 16:00 of GetCurrentCalendarTime on the realm; Riggle takes fish until 17:00
local function ContestAt(now, offset)
    local days = math.floor((now + offset) / DAY)
    local weekday = (days + 4) % 7 + 1
    local contest = ContestOn(days - (weekday - X.SCHEDULE.weekday) % 7, offset)
    if contest.turnInEnd <= now then
        contest = ContestOn(contest.sunday + 7, offset)
    end
    if now < contest.start then
        contest.phase = "before"
    elseif now < contest.stop then
        contest.phase = "on"
    else
        contest.phase = "turnin"
    end
    contest.now = now
    return contest
end

local kept -- { epoch, offset, contest }: the last answer of Contest.Current(), dropped with every correction

-- The contest running (phase "on" or "turnin") or the next one: data-model "The contest"; read only, one table for
-- every call of a realm second. `now` an epoch (tests).
function Contest.Current(now)
    local epoch, offset = Clock()
    if not epoch then
        return nil
    end
    if now then
        return ContestAt(now, offset)
    end
    if not (kept and kept.epoch == epoch and kept.offset == offset) then
        kept = { epoch = epoch, offset = offset, contest = ContestAt(epoch, offset) }
    end
    return kept.contest
end

function Contest.Phase()
    local contest = Contest.Current()
    return contest and contest.phase
end

-- The calendar (research R3): corrects the contest's start and end when the game's calendar lists holiday 301 on its
-- Sunday; a calendar that does not list it changes nothing. Never in chat lockdown (GetDayEvent's values are secret
-- then). The month offset is counted from the month the calendar shows.
-- GetDayEvent lists holiday 301 as HOLIDAY with its realm start and end when weekly holidays are shown (V107).
local function ReadCalendar()
    local calendar = C_Calendar
    if not (calendar and calendar.GetMonthInfo and calendar.GetNumDayEvents and calendar.GetDayEvent) then
        lastCalendar = "no calendar"
        return
    end
    if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then
        lastCalendar = "chat lockdown"
        return
    end
    local contest = Contest.Current()
    if not contest then
        return
    end
    local id = contest.id
    local wall = WallTime(contest.sunday * DAY)
    local shown = calendar.GetMonthInfo(0)
    if type(shown) ~= "table" or ns.IsSecret(shown.month) or not (shown.month and shown.year) then
        lastCalendar = "no month"
        return -- not read: the next check tries again
    end
    readFor = id
    local monthOffset = (wall.year * 12 + wall.month) - (shown.year * 12 + shown.month)
    if math.abs(monthOffset) > 1 then
        -- The player pages the calendar far from the contest's month: its events are not loaded there, so the last
        -- answer stands (the calendar holds the shown month and the ones beside it).
        lastCalendar = "month not loaded"
        return
    end
    local count = calendar.GetNumDayEvents(monthOffset, wall.monthDay)
    if ns.IsSecret(count) or type(count) ~= "number" then
        lastCalendar = "secret"
        return
    end
    for index = 1, count do
        local event = calendar.GetDayEvent(monthOffset, wall.monthDay, index)
        if type(event) == "table" and not ns.IsSecret(event.eventID) and event.eventID == X.HOLIDAY
            and event.calendarType == "HOLIDAY" and type(event.startTime) == "table"
            and type(event.endTime) == "table" then
            local start, stop = WallSeconds(event.startTime), WallSeconds(event.endTime)
            if stop > start then
                corrections[id], kept = { start = start, stop = stop }, nil
                lastCalendar = "listed"
                return
            end
        end
    end
    corrections[id], kept = nil, nil
    lastCalendar = "not listed"
end
private.ReadCalendar = ReadCalendar

local opened = false -- the calendar was asked for this session
local placed = false -- its month was looked at once this session (PlaceMonth)

-- Until the player first opens it, the game's calendar stands on November 2004 (seen 2027-01-02), where the contest's
-- month is not loaded and OpenCalendar does not move it: the addon then puts it on the current month, as the game does
-- each time its calendar window opens. Once a session, and never under an open calendar window, whose month is the
-- player's. Without the realm's clock or a readable month yet, the next read tries again.
local function PlaceMonth()
    local calendar = C_Calendar
    if placed or not (calendar and calendar.GetMonthInfo and calendar.SetAbsMonth) or not Clock() then
        return
    end
    local now, shown = C_DateAndTime.GetCurrentCalendarTime(), calendar.GetMonthInfo(0)
    if type(shown) ~= "table" or ns.IsSecret(shown.month) or not (shown.month and shown.year) then
        return
    end
    placed = true -- before the call, which may bring its event at once
    if CalendarFrame and CalendarFrame:IsShown() then
        return
    end
    if math.abs((now.year * 12 + now.month) - (shown.year * 12 + shown.month)) > 1 then
        calendar.SetAbsMonth(now.month, now.year) -- VERIFY(V134): the contest is listed without opening the calendar
    end
end

-- The calendar read again when the contest changed since its last read (a session across a Sunday: Notices.lua's
-- check asks); the game's calendar keeps its month loaded, so no OpenCalendar. Never opened, it has nothing to read.
function private.ReadCalendarFor(id)
    if opened and readFor ~= id then
        PlaceMonth()
        ReadCalendar()
        return true
    end
    return false
end

-- Loads the calendar's month from the server, as the game's calendar button does, and reads it: once a session, when
-- the helper is on (the login, its switch) or the player opens the contest window. Until then the schedule is the
-- clock's.
function Contest.OpenCalendar()
    if opened then
        return
    end
    opened = true
    PlaceMonth()
    if C_Calendar and C_Calendar.OpenCalendar then
        C_Calendar.OpenCalendar()
    end
    ReadCalendar()
end

local function OpenIfOn()
    if Contest.IsOn() then
        Contest.OpenCalendar()
    end
end

ns.RegisterEvent("PLAYER_LOGIN", OpenIfOn)
ns.On("SETTINGS_CHANGED", function(key)
    if key == "contestHelper" then
        OpenIfOn()
    end
end)
ns.RegisterEvent("CALENDAR_UPDATE_EVENT_LIST", function()
    if opened then
        PlaceMonth()
    end
    ReadCalendar()
end)

-- Times as the player's game clock shows them (research R4): realm or local time, 24 or 12 hours.
local function CVarOn(name)
    return C_CVar and C_CVar.GetCVar and C_CVar.GetCVar(name) == "1"
end

local function ClockTime(epoch)
    if CVarOn("timeMgrUseLocalTime") then
        local t = date("*t", epoch)
        return t.hour, t.min, t.wday
    end
    local _, offset = Clock()
    local t = WallTime(epoch + (offset or 0))
    return t.hour, t.minute, t.weekday
end

-- The texts are the addon's (ns.L), not the client's globals, which follow the client's language.
function Contest.TimeText(epoch)
    local hour, minute = ClockTime(epoch)
    if CVarOn("timeMgrUseMilitaryTime") then
        return ("%02d:%02d"):format(hour, minute)
    end
    local format = hour < 12 and L["%d:%02d AM"] or L["%d:%02d PM"]
    local twelve = hour % 12
    return format:format(twelve == 0 and 12 or twelve, minute)
end

-- The weekday's name: 1 is Sunday, as the calendar and os.date count.
local function WeekdayName(weekday)
    local names = { L["Sunday"], L["Monday"], L["Tuesday"], L["Wednesday"], L["Thursday"], L["Friday"], L["Saturday"] }
    return names[weekday]
end

function Contest.DayText(epoch)
    local _, _, weekday = ClockTime(epoch)
    local name = WeekdayName(weekday)
    return name and (name .. " " .. Contest.TimeText(epoch)) or Contest.TimeText(epoch)
end

-- "in 2 d 5 h", "in 3 h 20 min", "in 30 min"; whole minutes, rounded.
function Contest.CountdownText(seconds)
    if not seconds or seconds <= 0 then
        return L["now"]
    end
    local minutes = math.max(1, math.floor((seconds + 30) / 60))
    if minutes >= 1440 then
        local days, hours = math.floor(minutes / 1440), math.floor(minutes % 1440 / 60)
        return hours > 0 and L["in %d d %d h"]:format(days, hours) or L["in %d d"]:format(days)
    elseif minutes >= 60 then
        local hours, rest = math.floor(minutes / 60), minutes % 60
        return rest > 0 and L["in %d h %d min"]:format(hours, rest) or L["in %d h"]:format(hours)
    end
    return L["in %d min"]:format(minutes)
end

-- "1:12": hours and minutes left, the minutes rounded up (30 seconds left read 0:01).
function private.HoursMinutes(seconds)
    local minutes = math.max(0, math.ceil((seconds or 0) / 60))
    return ("%d:%02d"):format(math.floor(minutes / 60), minutes % 60)
end

-- The switches (contracts/contest.md).
function Contest.IsOn()
    return ns.db ~= nil and ns.db.settings.contestHelper == true
end

-- Notices and toasts: the main switch, and only on a character that knows Fishing (research R7).
function Contest.Enabled()
    return Contest.IsOn() and ns.Skill.Get() ~= nil
end

-- The player on Stranglethorn Vale's map or a map under it (a cave on the coast): the addon's parent walk.
function Contest.InZone()
    for mapID in ns.MapAndParents(C_Map.GetBestMapForUnit("player")) do
        if mapID == X.MAP then
            return true
        end
    end
    return false
end

-- The areas on the maps (research R22): the main switch, the row, and "always" or the contest day's window (Sunday
-- 13:00 to the contest's end).
function Contest.AreasShown()
    local settings = ns.db and ns.db.settings
    if not (settings and Contest.IsOn() and settings.contestAreas) then
        return false
    end
    if settings.contestAreasWhen == "always" then
        return true
    end
    local contest = Contest.Current()
    return contest ~= nil and contest.now >= contest.dayFrom and contest.now < contest.stop
end

-- The realm's key of the account's notices: realms in other time zones hold the same Sunday's contest at other
-- hours, and the contest's ID (the wall time's start) is the same on all of them.
local function RealmKey()
    local realm = GetRealmName and GetRealmName()
    return (type(realm) == "string" and not ns.IsSecret(realm)) and realm or "?"
end

-- The saved state of `contest` (research R9): the account's { [realm] = { id, shown } } (each realm its own contest:
-- realms in other time zones are on other weeks' contests at times) and the character's { id, pinned, pinOwed, reached,
-- fished, winners, won, titleUntil }, each replaced when its contest changes; the title's end is carried while ahead.
-- Returns this realm's account table and the character's.
function private.State(contest)
    local db, charDB = ns.db, ns.charDB
    if type(db.contest) ~= "table" then
        db.contest = {}
    end
    local realm = RealmKey()
    local account = db.contest[realm]
    if type(account) ~= "table" or account.id ~= contest.id then
        account = { id = contest.id, shown = {} }
        db.contest[realm] = account
    end
    account.shown = type(account.shown) == "table" and account.shown or {}
    local char = charDB.contest
    if type(char) ~= "table" or char.id ~= contest.id then
        local title = type(char) == "table" and tonumber(char.titleUntil)
        charDB.contest = { id = contest.id, fished = 0, winners = 0,
            titleUntil = title and title > (contest.now or 0) and title or nil }
    end
    return account, charDB.contest
end

-- The contest's status (contracts/contest.md): { phase, text, line }: the window's line and the minimap menu's entry;
-- phase nil while the realm's clock gives nothing.
function Contest.Status()
    local contest = Contest.Current()
    if not contest then
        return { text = L["The realm's time is not known yet"], line = L["Extravaganza"] }
    end
    local status = { phase = contest.phase }
    if contest.phase == "before" then
        local countdown = Contest.CountdownText(contest.start - contest.now)
        status.text = L["Next contest: %s (%s)"]:format(Contest.DayText(contest.start), countdown)
        status.line = L["Extravaganza: %s"]:format(countdown)
    elseif contest.phase == "on" then
        local left = private.HoursMinutes(contest.stop - contest.now)
        status.text = L["The contest is on: %s left"]:format(left)
        status.line = L["Extravaganza: on, %s left"]:format(left)
    else
        local turnIn = Contest.TimeText(contest.turnInEnd)
        status.text = L["The schools are gone; Riggle Bassbait takes fish until %s"]:format(turnIn)
        status.line = L["Extravaganza: turn in until %s"]:format(turnIn)
    end
    return status
end

-- The chat line of /okf event: the countdown before, the counter during the contest, the turn-in after it.
function Contest.StatusLine()
    local contest = Contest.Current()
    if contest and contest.phase == "before" then
        return L["Stranglethorn Fishing Extravaganza %s"]:format(Contest.CountdownText(contest.start - contest.now))
    elseif contest and contest.phase == "on" then
        return Contest.CounterText()
    end
    return Contest.Status().text
end

-- The minimap tooltip's line: within a day before the start, during the contest and its turn-in hour, with the main
-- switch on; else nil.
function Contest.TooltipLine()
    local contest = Contest.IsOn() and Contest.Current()
    if not contest or (contest.phase == "before" and contest.start - contest.now > DAY) then
        return nil
    end
    return Contest.Status().line
end

-- The lines of /okf debug's "Contest" section (contracts/contest.md "Debug"), English as the whole report: the clock,
-- the contest's epochs and their source, the phase, the calendar's last answer, the switches, the saved state as it is
-- (read, never reset here), the Tastyfish in the bags and the contest map's size.
function Contest.Describe()
    local lines = {}
    local epoch, offset = Clock()
    if not epoch then
        table.insert(lines, "clock: none")
    else
        table.insert(lines, ("clock: epoch %d, realm offset %d s"):format(epoch, offset))
    end
    local contest = Contest.Current()
    if contest then
        table.insert(lines, ("contest: id %d, start %d, stop %d, turn-in end %d, from %s, phase %s"):format(contest.id,
            contest.start, contest.stop, contest.turnInEnd, contest.fromCalendar and "calendar" or "clock",
            contest.phase))
    end
    table.insert(lines, "calendar: " .. tostring(lastCalendar))
    local account = ns.db and type(ns.db.contest) == "table" and ns.db.contest[RealmKey()]
    if type(account) == "table" then
        local shown = {}
        for key in pairs(type(account.shown) == "table" and account.shown or {}) do
            table.insert(shown, tostring(key))
        end
        table.sort(shown)
        table.insert(lines, ("account on this realm: id %s, shown %s"):format(tostring(account.id),
            #shown > 0 and table.concat(shown, ",") or "none"))
    end
    local char = ns.charDB and ns.charDB.contest
    if type(char) == "table" then
        table.insert(lines, ("character: id %s, pinned %s%s, reached %s, fished %s s, winners %s, won %s, "
            .. "title until %s"):format(tostring(char.id), tostring(char.pinned == true),
            char.pinOwed and " (owed)" or "", tostring(char.reached == true), tostring(char.fished),
            tostring(char.winners), tostring(char.won == true), tostring(char.titleUntil)))
    end
    table.insert(lines, ("tastyfish in the bags: %d"):format(private.ItemCount(X.TASTYFISH)))
    local squares, best = Contest.Squares()
    table.insert(lines, ("map: %d squares, best %s"):format(ns.CountKeys(squares), tostring(best)))
    return lines
end
