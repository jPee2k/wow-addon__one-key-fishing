-- AuctionButton: the "Scan fish prices" button above the top right corner of the auction house window. The scan
-- itself is Catch/Auction.lua's; the button follows its progress through AUCTION_STATE. It is hidden while the
-- prices come from Auctionator (specs/019-auctionator-prices): there is nothing to scan then; and while the player
-- turned it off on the "Auction prices" page (settings.auctionButton, specs/038-auction-scan-button), which leaves the
-- other scan routes as they are. Shift + drag moves it; its place is kept for the account as an offset from the
-- window's top right corner (db.auctionButtonPos), so a window another addon moves takes it along.
local _, ns = ...
local L = ns.L

local AuctionButton = {}
ns.AuctionButton = AuctionButton

local DEFAULT_X, DEFAULT_Y = -24, 2 -- the place of 1.9.0

local button
local dragging = false -- a Shift drag started and has not ended
local shiftPress = false -- the last left press began with Shift held: it may drag, and its click never scans

-- One coordinate of a saved place: a finite number (value == value refuses NaN). No bound on its size: a wide UI
-- has offsets in the thousands, and the clamp keeps any place on the screen.
local function IsOffset(value)
    return type(value) == "number" and value == value and math.abs(value) ~= math.huge
end

-- The saved offset when it is a place, else nil (the default).
local function SavedPlace()
    local place = ns.db.auctionButtonPos
    if type(place) == "table" and IsOffset(place[1]) and IsOffset(place[2]) then
        return place[1], place[2]
    end
end

-- Kept on the screen only at a place the player chose (and while dragging): at the default place it behaves as in
-- 1.9.0, so a window another addon put at the screen's top edge does not get the button pushed over its close button.
local function Place()
    local x, y = SavedPlace()
    button:ClearAllPoints()
    button:SetPoint("BOTTOMRIGHT", AuctionHouseFrame, "TOPRIGHT", x or DEFAULT_X, y or DEFAULT_Y)
    -- VERIFY(V117): a saved offset that would put the button off a smaller screen or UI scale leaves it on the screen
    button:SetClampedToScreen(x ~= nil)
end

local function Round(value)
    return math.floor(value + 0.5)
end

-- The end of a Shift drag (the mouse released; the button hidden: the auction house closed, the setting turned off;
-- or disabled mid-drag, see Update). Only the first of them acts. The game anchors a moved frame to UIParent; the
-- place is turned back into an offset from the window, saved, and the button anchored to the window again. When an
-- edge reads nil (the window hiding as it closes may have no valid rectangle), nothing is written and the last saved
-- place stays.
local function EndDrag()
    if not dragging then
        return
    end
    dragging = false
    button:StopMovingOrSizing()
    local right, bottom = button:GetRight(), button:GetBottom()
    local windowRight, windowTop = AuctionHouseFrame:GetRight(), AuctionHouseFrame:GetTop()
    if right and bottom and windowRight and windowTop then
        local x, y = Round(right - windowRight), Round(bottom - windowTop)
        -- Dropped back at the default place: no chosen place (unclamped, as in 1.9.0).
        ns.db.auctionButtonPos = (x ~= DEFAULT_X or y ~= DEFAULT_Y) and { x, y } or nil
    end
    Place()
end

local function Update()
    if not button then
        return
    end
    local state = ns.Auction.GetState()
    local _, done, total = ns.Auction.GetProgress()
    if state == "scanning" then
        button:SetText((L["Scanning %d/%d"]):format(done, total))
    elseif state == "stalled" then
        button:SetText(L["Auction house not answering"])
    else
        button:SetText(L["Scan fish prices"])
    end
    -- The Shift hint only while the button is usable: whether the game lets the player drag a disabled button (a scan
    -- running, the auction house not answering) is not known (V116), so the tooltip promises nothing then. Set before
    -- ns.UpdateScanButton, whose SetReason redraws a tooltip the button shows.
    button.hint = ns.Auction.CanScan() and L["Shift + drag to move"] or nil
    -- UI/Widgets.lua: shown (here also by the switch, which only this button follows), enabled by Auction.CanScan,
    -- the reason on hover.
    ns.UpdateScanButton(button, ns.db.settings.auctionButton ~= true)
    if dragging and not button:IsEnabled() then
        EndDrag() -- disabled mid-drag (a scan started, the auction house stopped answering): drop it where it is
    end
end

-- Made when the auction house first opens.
local function Ensure()
    if button or not AuctionHouseFrame then
        return
    end
    button = ns.CreateButton(AuctionHouseFrame, "", 150, function()
        -- A plain click scans; the click of a drag's press and a Shift press that moved nothing do not (a drag starts
        -- only from a Shift press). Shift is read at the press (OnMouseDown), not at the release.
        if shiftPress then
            return
        end
        ns.Auction.Scan()
    end)
    -- Wide enough for the longest text it shows, so it keeps its size while the count goes up.
    for _, text in ipairs({ L["Scan fish prices"], (L["Scanning %d/%d"]):format(999, 999),
        L["Auction house not answering"] }) do
        button:SetText(text)
        button.minWidth = button:GetWidth() or button.minWidth
    end
    button:SetMovable(true)
    -- Above the window's own panels (the item list, the categories): a button dropped over them stays in front and
    -- clickable.
    button:SetFrameLevel(AuctionHouseFrame:GetFrameLevel() + 100)
    -- Hooks, not scripts: the template's own OnMouseDown / OnMouseUp draw the pressed look (research R4).
    button:HookScript("OnMouseDown", function(self, mouseButton)
        -- Only the left button's press decides (the button clicks and drags by it): another button pressed while the
        -- left one is held (a drag running, a Shift press not yet released) must not turn its click into a scan.
        if mouseButton ~= "LeftButton" then
            return
        end
        -- A drag only for a press with Shift: a plain click that moves the mouse a little starts no drag, so the game
        -- sends its click and it scans, as in 1.9.0. The press decides once: Shift let go before the mouse moves
        -- still drags, and the click of a Shift press never scans.
        shiftPress = IsShiftKeyDown() and true or false
        if shiftPress then
            self:RegisterForDrag("LeftButton")
        else
            self:RegisterForDrag()
        end
    end)
    -- VERIFY(V116): a Shift drag of this child of AuctionHouseFrame moves it with the mouse; the drag registered in
    -- the press's own OnMouseDown applies to that press; the click after it is swallowed; the re-anchor keeps it where
    -- it was released; it is not left drawn pressed; dropped over the item list it stays in front
    button:HookScript("OnDragStart", function(self)
        -- Only while usable (the tooltip names the drag only then): whether a disabled button gets the drag's end
        -- is not known (V116).
        if shiftPress and self:IsEnabled() then
            dragging = true
            self:SetClampedToScreen(true)
            self:StartMoving()
        end
    end)
    button:HookScript("OnDragStop", EndDrag)
    button:HookScript("OnHide", EndDrag)
    Place()
    Update()
end

-- "Reset position" on the "Auction prices" page: the default place, at once when the button exists, else at the next
-- opening of the auction house.
function AuctionButton.ResetPosition()
    ns.db.auctionButtonPos = nil
    if button then
        Place()
    end
end

ns.RegisterEvent("AUCTION_HOUSE_SHOW", Ensure)
ns.On("AUCTION_STATE", Update)
-- The price source changed: a switch of the "Auction prices" page, or Auctionator failed (Prices.lua); or the
-- button's own switch (settings.auctionButton).
ns.On("SETTINGS_CHANGED", Update)
ns.On("PRICES_CHANGED", Update)
