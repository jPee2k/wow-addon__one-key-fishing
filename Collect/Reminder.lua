-- Reminder: calls the player back before the game logs the character out for inactivity, while collection mode is on
-- (specs/045-collection-mode). It only calls: the taskbar icon flashes, a sound rings three times and a chat line says
-- why. It gives no input, stops no logout and does not touch the away mark.
-- Seen in game 2026-11-26: the mark comes 5 minutes after the last input, PLAYER_CAMPING 25 minutes later, the logout
-- 20 s after that; moving the character clears the mark. The flash and the sound reach the player with the game in the
-- background, the sound only when "Sound in Background" was on before the window lost the focus.
local _, ns = ...
local L = ns.L
local Collect = ns.Collect
local P = Collect.private

local CALL_AFTER_MARK = 20 * 60 -- seconds; about 5 minutes before the logout
local CALL_AFTER_FOUND = 60 -- the mark was found, its beginning is not known
local CALL_AFTER_COUNTDOWN = 25 * 60 -- the next call, when the mark stays after a stopped countdown
local PLAYER_ASKED = 30 -- seconds after Logout() or Quit() in which a countdown is the player's own
local SOUND, RINGS, RING_GAP = 8960, 3, 1.5 -- the game's ready check
local LOUD_SECONDS = 8 -- the volume comes back this long after the last call
local TEST_DELAY = 10

local BACKGROUND = "Sound_EnableSoundWhenGameIsInBG"
local LOUD = { "Sound_EnableAllSound", "Sound_MasterVolume" }
local HELD_VALUE = "1" -- what the mode sets each of them to

---------------------------------------------------------------------------
-- The sound settings (constitution, Principle III): saved before the change, put back only while they hold the mode's
-- value
---------------------------------------------------------------------------
local function IsHeldValue(name)
    return tonumber(C_CVar.GetCVar(name)) == 1 -- the game may write "1" as "1.0"
end

local function PutBack(name, value)
    if IsHeldValue(name) then
        C_CVar.SetCVar(name, value)
    end
end

-- "Sound in Background" for the whole mode. A value already on needs nothing: it is the player's, or fishing mode's,
-- whose end is followed below.
local function HoldBackground()
    local state = P.State()
    if IsHeldValue(BACKGROUND) or P.Get("backgroundLeft", "boolean") then
        return
    end
    if not P.Get("background", "string") then
        state.background = C_CVar.GetCVar(BACKGROUND)
    end
    C_CVar.SetCVar(BACKGROUND, HELD_VALUE)
end

local holding = false -- from OnStart to the end, a logout or a /reload

-- While the mode is on, the setting is on, its own doing or fishing mode's; off, it was turned off by the player and is
-- left alone until the next start (state.backgroundLeft, saved, so a /reload keeps it). Not asked after fishing mode's
-- restore, which may turn it off too: its exit sends ACTION_STATE before that and MODE_CHANGED after it.
local function NoteHandChange()
    if holding and not IsHeldValue(BACKGROUND) then
        local state = P.State()
        state.background, state.backgroundLeft = nil, true
    end
end

ns.On("ACTION_STATE", NoteHandChange)

local function FishingHoldsBackground()
    return ns.Mode.IsActive() and ns.db.settings.backgroundSound == true
end

local function PutBackBackground()
    local value = P.Get("background", "string")
    if value then
        PutBack(BACKGROUND, value)
        P.State().background = nil
    end
end

-- Fishing mode has the same setting (settings.backgroundSound) and let go of it: its restore ran before this, so the
-- setting holds what it was before fishing mode. The collection takes it again, or gives back what it still holds.
local function FollowFishing()
    if Collect.IsActive() then
        HoldBackground()
    else
        PutBackBackground()
    end
end

ns.On("MODE_CHANGED", function(on)
    if not on and ns.db.settings.backgroundSound then
        FollowFishing()
    end
end)

ns.On("SETTINGS_CHANGED", function(key)
    if key == "backgroundSound" and ns.Mode.IsActive() and not ns.db.settings.backgroundSound then
        FollowFishing()
    end
end)

local calls = 0 -- the number of the last call; a newer one, or the end, stops the rings and the put-back of an older

local function PutBackLoud()
    local loud = P.Get("loud", "table")
    if loud then
        for _, name in ipairs(LOUD) do
            if type(loud[name]) == "string" then
                PutBack(name, loud[name])
            end
        end
        P.State().loud = nil
    end
end

local function TurnUp()
    if not P.Get("loud", "table") then -- a second call keeps the first saved values
        local saved = {}
        for _, name in ipairs(LOUD) do
            saved[name] = C_CVar.GetCVar(name)
        end
        P.State().loud = saved
    end
    for _, name in ipairs(LOUD) do
        C_CVar.SetCVar(name, HELD_VALUE)
    end
end

---------------------------------------------------------------------------
-- The call
---------------------------------------------------------------------------
local function Call(text)
    ns.Print(text) -- first: it comes also when the game knows no flash or refuses the sound
    if FlashClientIcon then
        FlashClientIcon()
    end
    calls = calls + 1
    local call = calls
    TurnUp()
    PlaySound(SOUND, "Master")
    for ring = 1, RINGS - 1 do
        C_Timer.After(ring * RING_GAP, function()
            if call == calls then
                PlaySound(SOUND, "Master")
            end
        end)
    end
    C_Timer.After(LOUD_SECONDS, function()
        if call == calls then
            PutBackLoud()
        end
    end)
end

local function Remind(text)
    local state = P.State()
    state.reminders = (P.Get("reminders", "number") or 0) + 1
    P.Log("reminder")
    Call(text)
end

local session = 0 -- grows at every end, so a test of an ended mode is dropped

-- /okf collect alarm: a call the count leaves out.
function P.Test()
    if not Collect.IsActive() then
        ns.Print(L["Turn on collection mode first."])
        return
    end
    ns.Print(L["The test rings in 10 seconds: put the game in the background."])
    local asked = session
    C_Timer.After(TEST_DELAY, function()
        if asked == session and Collect.IsActive() then
            Call(L["This is a test of the reminder."])
        end
    end)
end

---------------------------------------------------------------------------
-- The absence (saved, so a /reload keeps it): away, nextCall (nil once it came), known (the mark's beginning was seen)
---------------------------------------------------------------------------
-- nil while the game keeps the mark secret (the chat lockdown: a boss fight in an instance, a battleground).
local function IsMarked()
    local marked = UnitIsAFK("player")
    if ns.IsSecret(marked) then
        return nil
    end
    return marked and true or false
end

local function SetAway(delay, known)
    local state = P.State()
    state.away, state.nextCall, state.known = true, GetTime() + delay, known or nil
end

local function ClearAway()
    local state = P.State()
    state.away, state.nextCall, state.known = nil, nil, nil
end

-- Follows the mark; `seen`: its own event came just now, so its beginning is known.
local function FollowMark(seen)
    local marked, away = IsMarked(), P.Get("away", "boolean") or false
    if marked == nil then
        return -- the last known state stays
    end
    if marked and not away then
        SetAway(seen and CALL_AFTER_MARK or CALL_AFTER_FOUND, seen)
        P.Log("away")
    elseif away and not marked then
        ClearAway()
        P.Log("back")
    end
end

-- known: the mark's beginning was seen, so the time left is known too.
local function AwayText(known)
    if not known then
        return L["You have been away for a while: the game may log you out soon. Move your character to stay."]
    end
    return L["You have been away for a while: the game logs you out in about 5 minutes. Move your character to stay."]
end

function P.OnCheck()
    NoteHandChange()
    FollowMark(false)
    local nextCall = P.Get("nextCall", "number")
    if nextCall and GetTime() >= nextCall then
        local known = P.Get("known", "boolean")
        P.State().nextCall, P.State().known = nil, nil
        Remind(AwayText(known))
    end
end

ns.RegisterUnitEvent("PLAYER_FLAGS_CHANGED", "player", function()
    if Collect.IsActive() then
        FollowMark(true)
    end
end)

local askedAt -- when the player last asked for a logout or an exit

ns.RegisterEvent("PLAYER_CAMPING", function()
    if not Collect.IsActive() then
        return
    end
    P.Log("countdown")
    if askedAt and GetTime() - askedAt < PLAYER_ASKED then
        return
    end
    SetAway(CALL_AFTER_COUNTDOWN) -- also when the mark was not noticed yet; the next check finds a character back
    Remind(L["The game is logging you out for inactivity. Press Cancel in its window to stay."])
end)

---------------------------------------------------------------------------
-- Start and end
---------------------------------------------------------------------------
local hooked = false

-- A hook cannot be taken off, so it is set at the first start of a session.
local function Hook()
    if hooked then
        return
    end
    hooked = true
    for _, name in ipairs({ "Logout", "Quit" }) do
        if type(_G[name]) == "function" then
            hooksecurefunc(name, function() askedAt = GetTime() end)
        end
    end
end

-- how: "new", "again" (a running mode's new end) or "reload".
function P.OnStart(how)
    if how == "again" then
        return
    end
    Hook()
    if how == "new" then
        ClearAway()
        if not IsHeldValue(BACKGROUND) then
            P.State().background = nil -- kept for fishing mode since the last end, and changed by the player
        end
    end
    HoldBackground()
    holding = true
    if IsMarked() then
        FollowMark(false)
    end
end

-- The sound settings come back: at every end, a logout, a /reload, a login. Fishing mode may still need its own.
local function PutBackAll()
    calls = calls + 1
    PutBackLoud()
    PutBackBackground()
end

function P.OnStop()
    session = session + 1
    ClearAway()
    holding = false
    P.State().backgroundLeft = nil
    if FishingHoldsBackground() then
        calls = calls + 1
        PutBackLoud() -- the background waits for fishing mode's end (FollowFishing)
    else
        PutBackAll()
    end
end

-- Fishing mode's own handler ran first (it registered earlier), so the player's value is the last word. What it held
-- was turned off by the player only if it says so (resumeOwned).
ns.RegisterEvent("PLAYER_LOGOUT", function()
    if not FishingHoldsBackground() or (ns.charDB.resumeOwned or {})[BACKGROUND] then
        NoteHandChange()
    end
    holding = false
    PutBackAll()
end)

-- A logout has put the settings back already, and a crash leaves no saved file: only the absence is left to clear. The
-- put-back is a guard for a value that was saved all the same.
ns.RegisterEvent("PLAYER_ENTERING_WORLD", function(_, isInitialLogin)
    if isInitialLogin and type(ns.db.collect) == "table" then
        ClearAway()
        PutBackAll()
        ns.db.collect.backgroundLeft = nil
    end
end)
