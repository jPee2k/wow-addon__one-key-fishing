-- Contest/Notices: the contest's notices (spec 025, research R5 to R8, R11, R12): the thresholds before the start once
-- per account and contest, the start, the first winner and the end, held in instances and fights; the toasts of the
-- player's own events (40 Tastyfish with the pin on Riggle, a rare contest fish, the win), never held. Each notice is a
-- chat line with the window's link (R13) and CONTEST_NOTICE for the toast and the sound; the switches are checked
-- here, the views only show.
local _, ns = ...
local L = ns.L

local Contest = ns.Contest
local private = Contest.private
local X = ns.GameData.Extravaganza

local LOGIN_DELAY = 5 -- seconds after the login, as Fishing/Skill.lua waits for its notices
local TICK_SLOW = 900 -- the week's check: 15 minutes
local TICK_FAST = 15 -- within the last hour before the start and during the contest
local LAST_HOUR = 3600
local END_GRACE = 300 -- the end notice comes at most 5 minutes late, else it is dropped (research R8)
-- The notices before the start: key, seconds before it (nearest last).
local THRESHOLDS = { { "d1", 86400 }, { "h1", 3600 }, { "m30", 1800 }, { "m5", 300 } }
local WINNER_AFTER = 300 -- a yell of Riggle in the first 5 minutes is the start's, not a winner's
local WINNER_BEFORE = 60 -- nor one in the last minute: the end's yell may come a moment before the computed end
local LINK = "|cff33ff99|Haddon:OneKeyFishing:event|h[%s]|h|r"

-- A chat line with the window's link (its click opens the window, UI/ContestWindow.lua) and the toast's message;
-- castID names the cast of a catch's notice (the rare sound once a cast).
local function Notify(text, kind, sound, castID)
    ns.Print(text .. " " .. LINK:format(L["Extravaganza"]))
    ns.Fire("CONTEST_NOTICE", text, kind, sound, castID)
end

-- A notice of the schedule waits in an instance (dungeon, raid, battleground, arena, scenario) and in a fight.
local function Held()
    return (IsInInstance and IsInInstance()) == true or InCombatLockdown() == true
end

local lastPhase -- "<id>:<phase>" of the last check: CONTEST_CHANGED("phase") when it changes
local token = 0 -- the ticker's generation: a newer schedule drops the older timer
local dueAt -- GetTime() the pending timer fires at, nil without one

-- The next check: within the next threshold's moment, at most 15 minutes away, 15 seconds within the last hour, during
-- the contest and while the realm's clock gives nothing (contest nil). A timer pending for this moment or an earlier
-- one stays: its check schedules the next.
local function Schedule(contest)
    local delay = TICK_SLOW
    if not contest or contest.phase ~= "before" then
        delay = TICK_FAST
    else
        local left = contest.start - contest.now
        if left <= LAST_HOUR then
            delay = TICK_FAST
        end
        for _, threshold in ipairs(THRESHOLDS) do
            if left > threshold[2] then
                delay = math.min(delay, left - threshold[2])
            end
        end
    end
    delay = math.max(1, delay)
    local due = GetTime() + delay
    if dueAt and dueAt <= due then
        return
    end
    token, dueAt = token + 1, due
    local mine = token
    C_Timer.After(delay, function()
        if mine == token then
            dueAt = nil -- before the check, which arms the next one
            ns.Safe("Contest", Contest.Check)
        end
    end)
end

-- The notices before the start (research R5): the due thresholds are all marked, the nearest one shown with the true
-- time left; a missed one is never caught up.
local function Before(contest, shown, settings)
    local left = contest.start - contest.now
    local nearest
    for _, threshold in ipairs(THRESHOLDS) do -- farthest first, so the last due one is the nearest
        if left <= threshold[2] and not shown[threshold[1]] then
            nearest = threshold[1]
        end
    end
    if not nearest or not settings.contestBefore or Held() then
        return
    end
    for _, threshold in ipairs(THRESHOLDS) do
        if left <= threshold[2] then
            shown[threshold[1]] = true
        end
    end
    Notify(L["Stranglethorn Fishing Extravaganza %s"]:format(Contest.CountdownText(left)),
        nearest == "m5" and "warning" or "default")
end

-- The notices during the contest (research R6, R8): the start and the first winner only while it is on; the end only
-- within 5 minutes after it, else dropped; a threshold of a contest that started is dropped.
local function During(contest, shown, char, settings)
    for _, threshold in ipairs(THRESHOLDS) do
        shown[threshold[1]] = true
    end
    local quiet = not settings.contestDuring or Held()
    if contest.phase == "on" then
        if not shown.start and not quiet then
            shown.start = true
            Notify(L["The Extravaganza has begun"], "default")
        end
        if (tonumber(char.winners) or 0) > 0 and not shown.first and not quiet then
            shown.first = true
            Notify(L["The first winner is announced"], "warning")
        end
        return
    end
    shown.start, shown.first = true, true -- the turn-in hour: the contest's own notices are over
    if not shown["end"] then
        if contest.now - contest.stop > END_GRACE then
            shown["end"] = true
        elseif not quiet then
            shown["end"] = true
            Notify(L["The schools are gone; Riggle Bassbait takes fish until %s"]:format(
                Contest.TimeText(contest.turnInEnd)), "default")
        end
    end
end

-- The check of the notices: at login, on the ticker, on leaving an instance or a fight, on a zone change.
local CLOCK_TRIES = 8 -- checks 15 s apart while the realm's clock gives nothing (the login's first minutes)
local noClock = 0

function Contest.Check()
    local contest = Contest.Current()
    if not contest then
        -- No realm clock yet: asked again soon (2 minutes at most), so a clock that answers late still starts the
        -- ticker; a zone change, a fight's end or the calendar ask again after that.
        noClock = noClock + 1
        if noClock <= CLOCK_TRIES then
            Schedule(nil)
        end
        return
    end
    noClock = 0
    if private.ReadCalendarFor(contest.id) then
        contest = Contest.Current() -- the calendar's answer for a contest new to this session
    end
    local phase = contest.id .. ":" .. contest.phase
    if lastPhase and lastPhase ~= phase then
        ns.Fire("CONTEST_CHANGED", "phase")
    end
    lastPhase = phase
    private.Accrue(contest) -- the fishing time grows on the ticker too, whatever view reads it
    Schedule(contest)
    private.PinIfOwed(contest)
    if not Contest.Enabled() then
        return
    end
    local account, char = private.State(contest)
    local settings = ns.db.settings
    if contest.phase == "before" then
        Before(contest, account.shown, settings)
    else
        During(contest, account.shown, char, settings)
    end
end

local function Check()
    Contest.Check()
end

ns.RegisterEvent("PLAYER_LOGIN", function()
    -- The rewards a rare fish's notice names: asked now, so the notice shows their links, not "item:<id>".
    for _, reward in pairs(X.RARE) do
        if reward then
            C_Item.RequestLoadItemDataByID(reward)
        end
    end
    C_Timer.After(LOGIN_DELAY, function() ns.Safe("Contest", Check) end)
end)
-- A loading screen after the login (an instance left, a portal): at once; the login's and a /reload's own wait for the
-- delay above, after the calendar's correction was read.
ns.RegisterEvent("PLAYER_ENTERING_WORLD", function(_, isInitialLogin, isReloadingUi)
    if not (isInitialLogin or isReloadingUi) then
        Check()
    end
end)
ns.RegisterEvent("ZONE_CHANGED_NEW_AREA", Check)
ns.RegisterEvent("PLAYER_REGEN_ENABLED", Check)
ns.RegisterEvent("CALENDAR_UPDATE_EVENT_LIST", Check) -- after Schedule.lua read the calendar (TOC order)

-- Riggle Bassbait's yells (research R6): told by the sender's NPC ID, never by the text; from 5 minutes after the
-- start to the end each is a winner's, counted for the window ("on your layer"); the first gives its notice.
-- VERIFY(V109): Riggle's winner yells carry a readable GUID with 15077 in Stranglethorn; none in the first 5 minutes
-- is a winner's
ns.RegisterEvent("CHAT_MSG_MONSTER_YELL", function(_, ...)
    local guid = select(12, ...)
    if guid == nil or ns.IsSecret(guid) or type(guid) ~= "string" then
        return
    end
    if tonumber(ns.CreatureID(guid)) ~= X.NPCS.riggle.id then
        return
    end
    local contest = Contest.Current()
    if not (contest and contest.phase == "on" and contest.now >= contest.start + WINNER_AFTER
        and contest.now < contest.stop - WINNER_BEFORE) then
        return
    end
    local _, char = private.State(contest)
    char.winners = (tonumber(char.winners) or 0) + 1
    ns.Fire("CONTEST_CHANGED", "progress")
    Contest.Check()
end)

-- The pin on Riggle Bassbait at the first 40 of a contest (research R11): once per contest (pinned before the call, so
-- a refused or replaced pin is never retried), after the fight when 40 came in one (`pinOwed`, saved: a /reload in
-- the fight keeps it); `owedOnly` sets only a pin owed.
local function PinRiggle(contest, owedOnly)
    local _, char = private.State(contest)
    if owedOnly and not char.pinOwed then
        return
    end
    char.pinOwed = nil
    if char.pinned or not (contest.phase ~= "before" and Contest.Enabled() and ns.db.settings.contestPin) then
        return
    end
    char.pinned = true
    local riggle = X.NPCS.riggle
    local target = ns.MapPin.Target({ X.MAP }, riggle.x, riggle.y)
    if target then
        ns.MapPin.Set(target, L["Riggle Bassbait"], true)
    end
end

-- The bags reached 40 Tastyfish (Progress.lua): the loud toast with the rare sound, and the pin; once a contest
-- (FR-012: the first time), and never after the win (the fish kept for Jang's coin bags).
function private.Reached()
    local contest = Contest.Current()
    if not (contest and contest.phase ~= "before" and Contest.Enabled()) then
        return
    end
    local _, char = private.State(contest)
    if char.reached or char.won then
        return
    end
    char.reached = true
    Notify(L["40 Speckled Tastyfish: bring them to Riggle Bassbait"], "gain", "rare")
    if InCombatLockdown() then
        char.pinOwed = true
    else
        PinRiggle(contest)
    end
end

-- A pin owed from a fight (Check: the fight's end, the login, a zone change).
function private.PinIfOwed(contest)
    if not InCombatLockdown() then
        PinRiggle(contest, true)
    end
end

-- A rare contest fish (research R12): a loud toast with the fish (the loot's link names a hidden fish too),
-- Fishbot 5000 and the reward, with catch notifications off too. The first one of a loot asks for the rare sound with
-- the cast's ID: Fishing/Sound.lua plays it once a cast, whatever else of the loot asked for it.
ns.On("FISH_CAUGHT", function(items, castID)
    if not Contest.Enabled() then
        return
    end
    local sound = "rare"
    for _, item in ipairs(items) do
        local reward = item.itemID and X.RARE[item.itemID]
        if reward ~= nil then
            local fish = item.link or (ns.ItemDisplay(item.itemID))
            local text = reward and L["Rare fish: %s! Fishbot 5000 gives %s for it. Expires in 4 h"]:format(fish,
                (ns.ItemDisplay(reward))) or L["Rare fish: %s! Expires in 4 h"]:format(fish)
            Notify(text, "gain", sound, castID)
            sound = nil
        end
    end
end)

-- The win (research R12): the Master Angler quest's turn-in sets won (the counter gives way to "Master Angler") and
-- fires the loud toast with the warning sound; the title's end follows from its aura (Progress.lua).
-- VERIFY(V111): QUEST_TURNED_IN gives 8193, IsTitleKnown(37) after it, the aura's end out of combat
ns.RegisterEvent("QUEST_TURNED_IN", function(_, questID)
    if ns.IsSecret(questID) or tonumber(questID) ~= X.QUEST then
        return
    end
    local contest = Contest.Current()
    if contest then
        local _, char = private.State(contest)
        char.won = true
        ns.Fire("CONTEST_CHANGED", "progress")
    end
    if Contest.Enabled() then
        Notify(L["You are this week's Master Angler!"], "gain", "warning")
    end
    private.ReadTitleSoon()
end)
