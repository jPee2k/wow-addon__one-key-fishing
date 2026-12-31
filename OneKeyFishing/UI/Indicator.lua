-- Indicator: shows what the fishing key will do next, plus the remaining cast time while the bobber is out.
local _, ns = ...
local L = ns.L

local Indicator = {}
ns.Indicator = Indicator

local SIZE = 44
local BAR_WIDTH = 90
local DEFAULT_POSITION = { "CENTER", "CENTER", 0, -180 }
local HOOK_ICON = "Interface\\Icons\\INV_Misc_Fish_02"
-- The channel starts on the throw; the bobber needs about 1-2 s to land and become the soft target.
local BOBBER_GRACE_MS = 3000
local labels -- built on first use: the texts need the language, which is set after the files load

local function Label(kind)
    labels = labels or {
        cast = L["Cast"],
        hook = L["Hook!"],
        lure = L["Apply lure"],
        open = L["Open"],
    }
    return labels[kind]
end

local frame = CreateFrame("Frame", "OneKeyFishingIndicator", UIParent, "BackdropTemplate")
frame:SetSize(SIZE, SIZE)
frame:SetFrameStrata("MEDIUM")
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:RegisterForDrag("LeftButton")
frame:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12 })
frame:Hide()

frame.icon = frame:CreateTexture(nil, "ARTWORK")
frame.icon:SetPoint("TOPLEFT", 3, -3)
frame.icon:SetPoint("BOTTOMRIGHT", -3, 3)
frame.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

frame.key = frame:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
frame.key:SetPoint("TOPRIGHT", -4, -4)
frame.key:SetJustifyH("RIGHT") -- two keys (one per keyboard layout) stand on two lines

frame.label = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
frame.label:SetPoint("TOP", frame, "BOTTOM", 0, -2)

-- The hook state pulses so it is noticeable out of the corner of the eye.
local pulse = frame.icon:CreateAnimationGroup()
pulse:SetLooping("BOUNCE")
local fade = pulse:CreateAnimation("Alpha")
fade:SetFromAlpha(1)
fade:SetToAlpha(0.35)
fade:SetDuration(0.6)

-- Remaining channel time
local bar = CreateFrame("StatusBar", nil, frame)
bar:SetSize(BAR_WIDTH, 8)
bar:SetPoint("TOP", frame.label, "BOTTOM", 0, -3)
bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
bar:SetStatusBarColor(0.2, 0.7, 1)
bar.bg = bar:CreateTexture(nil, "BACKGROUND")
bar.bg:SetAllPoints()
bar.bg:SetColorTexture(0, 0, 0, 0.5)
bar.text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
bar.text:SetPoint("LEFT", bar, "RIGHT", 4, 0)
bar:Hide()

-- Fishing time of this session, below the cast bar's place.
frame.timer = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
frame.timer:SetPoint("TOP", frame.label, "BOTTOM", 0, -14)

-- The Extravaganza's counter (spec 025, research R15): two lines under the session time, in its place with the timer
-- off, while Contest.ShowsCounter("indicator").
frame.contest1 = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
frame.contest2 = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
frame.contest2:SetPoint("TOP", frame.contest1, "BOTTOM", 0, -2)

local COLORS = { green = { 0.1, 1, 0.1 }, red = { 1, 0.27, 0.27 } }
local WHITE = { 1, 1, 1 }
local function Paint(text, color)
    local c = COLORS[color] or WHITE
    text:SetTextColor(c[1], c[2], c[3])
end

local function FillContest(timerShown)
    local line1, line2, color2, color1
    if ns.Contest and ns.Contest.ShowsCounter("indicator") then
        line1, line2, color2, color1 = ns.Contest.CounterLines()
    end
    frame.contest1:ClearAllPoints()
    if timerShown then
        frame.contest1:SetPoint("TOP", frame.timer, "BOTTOM", 0, -2)
    else
        frame.contest1:SetPoint("TOP", frame.label, "BOTTOM", 0, -14)
    end
    frame.contest1:SetText(line1 or "")
    frame.contest2:SetText(line2 or "")
    Paint(frame.contest1, color1)
    Paint(frame.contest2, color2)
end

local timerElapsed = 0
frame:SetScript("OnUpdate", function(self, delta)
    timerElapsed = timerElapsed + delta
    if timerElapsed < 1 then
        return
    end
    timerElapsed = 0
    local timerShown = ns.db.settings.sessionTimer
    if timerShown then
        self.timer:SetText(ns.Stats.FormatTime(ns.Stats.GetSessionTime()))
    else
        self.timer:SetText("")
    end
    FillContest(timerShown)
end)

-- The cast's end (ms) and the second the bar's text shows. The channel is read when the bar shows, when a cast starts
-- and when the game changes it, not at every frame (and at every frame while the game gives none).
local castEnd, shownSecond

local function ReadCast()
    local _, _, _, startMS, endMS = UnitChannelInfo("player")
    castEnd, shownSecond = startMS and endMS, nil
    if castEnd then
        bar:SetMinMaxValues(0, endMS - startMS)
    end
end

bar:SetScript("OnShow", ReadCast)
bar:SetScript("OnUpdate", function(self)
    if not castEnd then
        ReadCast()
    end
    if not castEnd then
        return
    end
    local remaining = math.max(0, castEnd - GetTime() * 1000)
    self:SetValue(remaining)
    local second = math.floor(remaining / 1000 + 0.5)
    if second ~= shownSecond then
        shownSecond = second
        self.text:SetFormattedText("%d", second)
    end
end)
ns.On("FISHING_CAST_START", ReadCast)
ns.RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_UPDATE", "player", ReadCast)

---------------------------------------------------------------------------
-- State
---------------------------------------------------------------------------
local function IdleState()
    local kind, arg1, arg2 = ns.Action.Resolve()
    if kind == "lure" then
        return kind, C_Item.GetItemIconByID(arg1)
    elseif kind == "hat" then -- shown as a lure: the worn hat's icon (spec 037)
        return "lure", C_Item.GetItemIconByID(arg2)
    elseif kind == "open" then
        local info = C_Container.GetContainerItemInfo(arg1, arg2)
        return kind, info and info.iconFileID
    end
    return "cast", C_Spell.GetSpellTexture(ns.GetFishingSpellID() or ns.GameData.FishingSpells[1].spellID)
end

-- Channel start times (they identify the cast) of the cast whose bobber was targeted, and of the cast whose
-- grace timer is scheduled. Keyed by cast, so the order of the cast start events does not matter.
local bobberSeenCast, graceTimerCast

-- True when the hook would miss the bobber: it was targeted in this cast and is lost, or it never showed up
-- within the grace time. While the bobber is still flying, no warning. When the game hides the soft target's
-- identity (an instance) the bobber cannot be told apart, so no warning either: the key still hooks (spec 012).
local function ShowNoBobber()
    local targeted, known = ns.IsBobberTargeted()
    if not known then
        return false
    end
    local _, _, _, startMS = UnitChannelInfo("player")
    if not startMS then
        return not targeted
    end
    if targeted then
        bobberSeenCast = startMS
        return false
    end
    if bobberSeenCast == startMS then
        return true
    end
    local remaining = BOBBER_GRACE_MS - (GetTime() * 1000 - startMS)
    if remaining <= 0 then
        return true
    end
    if graceTimerCast ~= startMS then
        graceTimerCast = startMS
        C_Timer.After(remaining / 1000, Indicator.Update)
    end
    return false
end

local updateAsked = false -- an update waits for the next frame (UpdateSoon)

function Indicator.Update()
    updateAsked = false
    if not (ns.Mode.IsActive() and ns.db.settings.indicator) then
        pulse:Stop()
        frame:Hide()
        return
    end
    if ns.Action.IsPaused() then
        -- In a fight the key is paused (its overrides are dropped): no "Cast" or "Hook!" to offer.
        pulse:Stop()
        bar:Hide()
        frame.icon:SetTexture(select(2, IdleState()))
        frame.icon:SetAlpha(0.5)
        frame.label:SetText("|cffffd100" .. L["Paused in combat"] .. "|r")
        frame.key:SetText("")
        frame:Show()
        return
    end
    local kind, icon
    if ns.Action.IsChanneling() then
        kind, icon = "hook", HOOK_ICON
    else
        kind, icon = IdleState()
    end
    frame.icon:SetTexture(icon)
    frame.icon:SetAlpha(1) -- the paused state dims it; the hook's pulse animates from this base
    if kind == "hook" and ShowNoBobber() then
        -- The key would interact with something else (or nothing): warn instead of "Hook!".
        frame.label:SetText("|cffff4444" .. L["No bobber"] .. "|r")
    else
        frame.label:SetText(Label(kind))
    end
    frame.key:SetText(ns.KeyText("ONEKEYFISHING_ACTION", true, "", "\n"))
    if kind == "hook" then
        if not pulse:IsPlaying() then
            pulse:Play()
        end
        bar:Show()
    else
        pulse:Stop()
        bar:Hide()
    end
    frame:Show()
end

local function RunAsked()
    if updateAsked then
        ns.Safe("Indicator", Indicator.Update)
    end
end

-- One update for all the events of a frame (a catch sends five); none outside fishing mode, where the indicator is
-- hidden since MODE_CHANGED.
local function UpdateSoon()
    if not updateAsked and ns.Mode.IsActive() then
        updateAsked = true
        C_Timer.After(0, RunAsked)
    end
end

---------------------------------------------------------------------------
-- Position and locking
---------------------------------------------------------------------------
local function ApplyPosition()
    ns.PlaceFrame(frame, ns.db.indicatorPos, DEFAULT_POSITION) -- UI/Widgets.lua: a bad saved value gives the default
end

local function ApplyLock()
    frame:EnableMouse(not ns.db.settings.lockIndicator)
end

function Indicator.ResetPosition()
    ns.db.indicatorPos = nil
    ApplyPosition()
end

frame:SetScript("OnDragStart", frame.StartMoving)
frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    ns.db.indicatorPos = ns.FramePosition(self) or ns.db.indicatorPos
end)
frame:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("OneKeyFishing")
    GameTooltip:AddLine(L["Drag to move. Lock it in the settings."], 1, 1, 1)
    GameTooltip:Show()
end)
frame:SetScript("OnLeave", function() GameTooltip:Hide() end)

ns.RegisterEvent("PLAYER_LOGIN", function()
    ApplyPosition()
    ApplyLock()
end)

ns.On("SETTINGS_CHANGED", function()
    ApplyLock()
    Indicator.Update()
    FillContest(ns.db.settings.sessionTimer) -- a contest row switched: at once, not at the next second
end)
ns.On("CONTEST_CHANGED", function()
    FillContest(ns.db.settings.sessionTimer)
end)
local CONTAINER_DECIDED = 1.2 -- s after a loot window closed: Bags.lua has decided about a container left with loot
ns.On("MODE_CHANGED", function(active)
    Indicator.Update()
    if active then
        C_Timer.After(CONTAINER_DECIDED, Indicator.Update) -- a loot window may have closed just before
    end
end)
ns.On("ACTION_STATE", UpdateSoon)
ns.RegisterEvent("BAG_UPDATE_DELAYED", UpdateSoon)
-- The next action depends on the loot window: no container is opened over it.
ns.RegisterEvent("LOOT_READY", UpdateSoon)
ns.RegisterEvent("LOOT_CLOSED", function()
    UpdateSoon()
    if ns.Mode.IsActive() then
        C_Timer.After(CONTAINER_DECIDED, Indicator.Update)
    end
end)
ns.RegisterEvent("PLAYER_EQUIPMENT_CHANGED", UpdateSoon)
ns.RegisterEvent("UPDATE_BINDINGS", UpdateSoon)
ns.RegisterEvent("PLAYER_SOFT_INTERACT_CHANGED", UpdateSoon)
ns.RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player", function(_, unit)
    -- Also fires when a lure is applied to the pole or removed from it.
    if unit == "player" and ns.Mode.IsActive() then
        UpdateSoon()
        C_Timer.After(0.5, Indicator.Update) -- the lure state can still be the old one at this event
    end
end)
ns.On("LURE_READY", UpdateSoon) -- a lure came off cooldown
-- The lure the key offers depends on the Fishing skill (Bags.FindLure): a skill-up may make one usable.
ns.RegisterEvent("SKILL_LINES_CHANGED", UpdateSoon)
