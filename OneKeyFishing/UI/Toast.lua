-- Toast: short messages that rise and fade at a place of their own (catches, misses, warnings), and the placement
-- mode that moves that place (specs/034-notification-settings).
local _, ns = ...
local L = ns.L

local Toasts = {}
ns.Toasts = Toasts

local POOL_SIZE = 4
local DURATION = 3
-- A warning stays longer: the important notices (the contest's start in 5 minutes, a camp bonus's end) are read, not
-- glimpsed (the author's check of 2026-12-13).
local WARNING_DURATION = 10
local FADE_TIME = 1
local RISE = 24
local LINE_SPACING = 18
local WIDTH = 400

-- The three kinds of a notice (spec 034 D13, D15): the game's usual yellow, green and red font colours.
local COLORS = {
    default = { 1, 0.82, 0 },
    gain = { 0.1, 1, 0.1 },
    warning = { 1, 0.125, 0.125 },
}

-- The top of the screen, in the game's raid warning band (TOP -182): above the character's name and model, under the
-- error line ("No fish are hooked.", TOP -122) and the zone text. The container's top 220 px under the screen's top,
-- the lines rise from its bottom about 100 px. Anchored to the top, so a taller or smaller screen keeps the distance.
-- Checklist of 2026-12-02: CENTER +40 sat on the character's name; the author's own place was TOP -223.
-- Seen in game 2026-12-02 (V93, 2560x1440, UI scale 80 %): clear of the character, the bobber and the error line.
local DEFAULT_POSITION = { "TOP", "TOP", 0, -220 }

-- The lines rise from the container's bottom: the room above it they use, and the sample's room below it (buttons).
local ROOM_ABOVE = RISE + LINE_SPACING * (POOL_SIZE - 1) + 20
local ROOM_BELOW = 34

-- The container never takes the mouse (FR-018): clicks at the toasts reach the world. In the placement mode the
-- sample takes them and moves the container.
local container = CreateFrame("Frame", nil, UIParent)
container:SetSize(WIDTH, 20)
-- Over the addon's windows (HIGH, top-level) and the Settings panel (HIGH): a long line is never hidden under them
-- (checklist of 2026-12-02); the toasts take no mouse, so nothing under them loses a click.
container:SetFrameStrata("DIALOG")
container:EnableMouse(false)
container:SetMovable(true)
container:SetClampedToScreen(true)
-- The whole sample stays on the screen, and with it the lines' rising room (negative left and bottom, positive right
-- and top: the clamped rectangle grows past the container).
-- Seen in game 2026-12-02 (V95): dragged to every screen edge, the sample stays whole on the screen.
container:SetClampRectInsets(-10, 10, ROOM_ABOVE - 20, -ROOM_BELOW)

-- The saved place (db.toastPos, account-wide) or the default; never the indicator's (spec 034 D4). At file load no
-- saved data exists yet: the default until PLAYER_LOGIN.
function Toasts.ApplyPosition()
    ns.PlaceFrame(container, ns.db and ns.db.toastPos, DEFAULT_POSITION) -- UI/Widgets.lua: checks the saved value
end

function Toasts.ResetPosition()
    ns.db.toastPos = nil
    Toasts.ApplyPosition()
end

Toasts.ApplyPosition()
ns.RegisterEvent("PLAYER_LOGIN", Toasts.ApplyPosition)

local lines = {}
for i = 1, POOL_SIZE do
    local line = container:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    line:Hide()
    lines[i] = line
end

local function OnUpdate()
    local now, anyShown = GetTime(), false
    for _, line in ipairs(lines) do
        if line:IsShown() then
            local elapsed = now - line.start
            if elapsed >= line.duration then
                line:Hide()
            else
                anyShown = true
                -- Every line rises at one speed, over the usual time, then holds (a warning only stays longer): a
                -- newer line never catches up with an older one.
                local rise = RISE * math.min(elapsed, DURATION) / DURATION
                line:SetPoint("BOTTOM", container, "BOTTOM", 0, line.offset + rise)
                line:SetAlpha(math.min(1, (line.duration - elapsed) / FADE_TIME))
            end
        end
    end
    if not anyShown then
        container:SetScript("OnUpdate", nil)
    end
end

-- One line in the colour of its kind: "default" (nil), "gain" or "warning" (spec 034, research R2), for DURATION (a
-- warning, or a notice asked `long`, for WARNING_DURATION). Each notice checks its own switch before it calls this:
-- the handlers below for the catches, the source modules for the warnings.
function ns.Toast(text, kind, long)
    -- Reuse a free line, or the one that ends first.
    local target
    for _, line in ipairs(lines) do
        if not line:IsShown() then
            target = target or line
        end
    end
    if not target then
        target = lines[1]
        for _, line in ipairs(lines) do
            if line.start + line.duration < target.start + target.duration then
                target = line
            end
        end
    end
    target:SetText(text)
    target:SetTextColor(unpack(COLORS[kind] or COLORS.default))
    target.start = GetTime()
    target.duration = (kind == "warning" or long) and WARNING_DURATION or DURATION
    target.offset = 0
    target:SetAlpha(1)
    target:Show()
    -- The older lines move up only as far as they must to clear the newer one below them, newest first: a warning that
    -- outlives several short notices stays within the pool's height (its offset at most 3 lines up).
    local shown = {}
    for _, line in ipairs(lines) do
        if line:IsShown() and line ~= target then
            table.insert(shown, line)
        end
    end
    table.sort(shown, function(a, b) return a.start > b.start end)
    local below = target
    for _, line in ipairs(shown) do
        line.offset = math.max(line.offset, below.offset + LINE_SPACING)
        below = line
    end
    container:SetScript("OnUpdate", OnUpdate)
end

---------------------------------------------------------------------------
-- The placement mode (FR-016 to FR-020)
---------------------------------------------------------------------------
local sample -- built at the first start: the texts need the language
local placing, fromPage, dragging = false, false, false

local function InFight()
    return InCombatLockdown() or ns.Mode.InFight()
end

local function SavePosition()
    ns.db.toastPos = ns.FramePosition(container) or ns.db.toastPos
end

-- A drag in progress ends where the mouse is, and that place is kept (a fight, Escape, "Done").
local function StopDrag()
    if dragging then
        dragging = false
        container:StopMovingOrSizing()
        SavePosition()
    end
end

local function SampleLine(text, kind, y)
    local line = sample:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    line:SetPoint("BOTTOM", container, "BOTTOM", 0, y)
    line:SetText(text)
    line:SetTextColor(unpack(COLORS[kind]))
end

local function BuildSample()
    sample = CreateFrame("Frame", "OneKeyFishingToastSample", container, "BackdropTemplate")
    sample:Hide()
    sample:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", -10, -ROOM_BELOW)
    sample:SetPoint("TOPRIGHT", container, "BOTTOMRIGHT", 10, ROOM_ABOVE)
    sample:SetFrameStrata("DIALOG")
    sample:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    sample:SetBackdropColor(0, 0, 0, 0.6)
    sample:EnableMouse(true)
    sample:RegisterForDrag("LeftButton")
    sample:SetScript("OnDragStart", function()
        dragging = true
        container:StartMoving()
    end)
    sample:SetScript("OnDragStop", StopDrag)
    -- Escape (UISpecialFrames) and every other hide end the mode, opening nothing.
    sample:SetScript("OnHide", function() Toasts.StopPlacement(false) end)
    table.insert(UISpecialFrames, "OneKeyFishingToastSample")

    local hint = sample:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    hint:SetPoint("TOP", sample, "TOP", 0, -8)
    hint:SetText(L["Drag to place the notifications."])
    SampleLine(L["A warning"], "warning", LINE_SPACING * 2)
    SampleLine(L["Good news"], "gain", LINE_SPACING)
    SampleLine(L["A notice"], "default", 0)
    local done = ns.CreateButton(sample, L["Done"], 100, function() Toasts.StopPlacement(true) end)
    done:SetPoint("BOTTOMRIGHT", sample, "BOTTOM", -4, 6)
    local reset = ns.CreateButton(sample, L["Reset"], 100, function() Toasts.ResetPosition() end)
    reset:SetPoint("BOTTOMLEFT", sample, "BOTTOM", 4, 6)
end

function Toasts.IsPlacing()
    return placing
end

-- From the page's "Move notifications" (fromPage) or /okf toasts. Not in a fight (FR-019). A second start keeps the
-- sample where it is; from the page (opened again during the mode) it closes the panel too, and "Done" opens it.
-- Only the page's button closes the panel, and only with no game setting left unapplied: Close would then show the
-- game's discard popup from addon code (review round 3); the sample shows over the open panel instead (DIALOG).
function Toasts.StartPlacement(fromSettings)
    if InFight() then
        ns.Print(L["Notifications cannot be moved in combat."])
        return
    end
    if not sample then
        BuildSample()
    end
    fromPage = fromPage or fromSettings == true
    -- The panel covers the screen's centre; closed with Close(true) it opens no game menu (spike S1 of spec 034).
    -- Seen in game 2026-12-02 (V94): the page's button closes the panel, "Done" opens the page again, a pending key
    -- binding is kept, and a later fight's game panels and raid marker are not blocked.
    if fromSettings and SettingsPanel and SettingsPanel:IsShown()
        and not (SettingsPanel.HasUnappliedSettings and SettingsPanel:HasUnappliedSettings()) then
        SettingsPanel:Close(true)
    end
    if not placing then
        placing = true
        sample:Show()
    end
end

-- reopen: "Done" opens the Notifications page again when the mode started from it, out of a fight.
function Toasts.StopPlacement(reopen)
    if not placing then
        return
    end
    StopDrag()
    placing = false
    local reopenPage = reopen and fromPage and not InFight()
    fromPage = false
    if sample:IsShown() then
        sample:Hide()
    end
    if reopenPage then
        ns.SettingsUI.OpenNotifications()
    end
end

-- A fight ends the mode before the lockdown, keeping the last place (FR-019).
ns.RegisterEvent("PLAYER_REGEN_DISABLED", function() Toasts.StopPlacement(false) end)

-- A trophy new to the account (spec 023): CatchDB settles the cast first (TOC order), so ITEM_FIRST_CAUGHT of a cast
-- comes before this module's FISH_CAUGHT of it. The trophy gets its own loud notice in place of the catch line.
local firstTrophies, firstCast = {}, nil

ns.On("ITEM_FIRST_CAUGHT", function(itemID, castID)
    if ns.Catalog.ItemKind(itemID) == "trophies" then
        if firstCast ~= castID then
            firstTrophies, firstCast = {}, castID
        end
        firstTrophies[itemID] = true
    end
end)

ns.On("FISH_CAUGHT", function(items, castID)
    -- With the trophy notice off (spec 034), a new trophy is shown in the catch line like any other item.
    local trophies = firstCast == castID and ns.db.settings.trophyToasts == true and firstTrophies or {}
    firstTrophies, firstCast = {}, nil
    local parts, new = {}, {}
    for _, item in ipairs(items) do
        if trophies[item.itemID] == true then
            trophies[item.itemID] = "shown" -- one notice for a trophy in two loot slots
            table.insert(new, item.link)
        elseif not trophies[item.itemID] then
            table.insert(parts, item.quantity > 1 and ("%s x%d"):format(item.link, item.quantity) or item.link)
        end
    end
    if #parts > 0 and ns.db.settings.toasts then
        ns.Toast(L["Caught: %s"]:format(table.concat(parts, ", ")), "default")
    end
    if #new > 0 then
        -- The count already holds every new trophy of the cast: each notice shows the count after its own catch.
        local caught, total = ns.Catalog.TrophyCount()
        for index, link in ipairs(new) do
            ns.Toast(L["New trophy: %s (%d/%d)"]:format(link, caught - #new + index, total), "gain")
        end
    end
end)

-- A cast the player cut short (spec 032, Catch.IsCut) is no miss: no notice. The miss has its own switch (spec 034).
ns.On("FISH_MISSED", function(castID)
    if not ns.db.settings.missToasts or ns.Catch.IsCut(castID) then
        return
    end
    ns.Toast(L["Nothing caught"], "default")
end)

-- A warning about an event: red, with the game's warning sound when the player turned it on (Fishing/Sound.lua).
local function Warn(text)
    ns.Toast(text, "warning")
    ns.Sound.PlayWarning()
end

-- The next-rank notices of Fishing/Skill.lua, which checks their setting: loud is the cap (a warning), else "can
-- learn" (a gain).
ns.On("SKILL_WARNING", function(text, loud)
    if loud then
        Warn(text)
    else
        ns.Toast(text, "gain")
    end
end)

-- A camp bonus ends in 5 minutes or has ended (Fishing/Camp.lua, spec 020, which checks its setting).
ns.On("CAMP_BONUS_WARNING", Warn)

-- Luremaster without a lure at hand (Fishing/Luremaster.lua, spec 028, which checks its setting).
ns.On("LURE_WARNING", Warn)

-- A fishing pool notice (Pools/Hover.lua, spec 040, which checks its switch and the fight): the tip once per account,
-- a pool nearby once per spot and session.
ns.On("POOL_NOTICE", function(text, isTip)
    ns.Toast(text, "default", isTip) -- the tip stays as long as a warning: it is read, not glimpsed
end)

-- A notice of the Extravaganza helper (Contest/, spec 025 R12), which checks its switches: the toast in its kind's
-- colour; the warning sound for the warning kind or when the notice asks for it (the own win, a gain). The rare sound
-- is Fishing/Sound.lua's.
ns.On("CONTEST_NOTICE", function(text, kind, sound)
    if kind == "warning" then
        Warn(text)
        return
    end
    ns.Toast(text, kind)
    if sound == "warning" then
        ns.Sound.PlayWarning()
    end
end)

-- Core/MapPin.lua set the game's map pin at placeName, or the game refused it (nil): the answer to a click, so no
-- switch; the refusal is red but plays no warning sound (the player is looking already, spec 034 clarifications). The
-- contest's automatic pin at 40 (auto true, spec 025 R11) shows no toast: its own notice already says where to go.
ns.On("MAP_PIN_SET", function(placeName, auto)
    if auto then
        return
    elseif placeName then
        ns.Toast((L["Map pin: %s. Open the world map to see it."]):format(placeName), "default")
    else
        ns.Toast(L["The game did not accept the map pin."], "warning")
    end
end)
