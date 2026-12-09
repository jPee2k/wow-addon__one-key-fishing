-- UI/AuctionButton.lua: the scan button above the auction house window (specs/038-auction-scan-button): its switch
-- on the "Auction prices" page (User Story 1), the Shift drag, its saved place and "Reset position" (User Story 2),
-- and Auctionator's prices (User Story 3). The window sits at 100..900 x 442..980 of a 1920 x 1080 screen.

AuctionHouseFrame = CreateFrame("Frame", "AuctionHouseFrame")
AuctionHouseFrame:SetSize(800, 538)
AuctionHouseFrame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 100, -100)
load_addon()

local L = ns.L
local HINT = L["Shift + drag to move"]

local scans = 0
local scan = ns.Auction.Scan
ns.Auction.Scan = function()
    scans = scans + 1
end

local function auctionButton()
    for _, text in ipairs({ L["Scan fish prices"], L["Auction house not answering"] }) do
        local button = find_frame(text, AuctionHouseFrame)
        if button then
            return button
        end
    end
    for _, frame in ipairs(frames) do
        if frame.hint == HINT then
            return frame
        end
    end
end

local function setting(on)
    ns.db.settings.auctionButton = on
    ns.Fire("SETTINGS_CHANGED", "auctionButton")
end

local function place(button)
    local args = assert(anchor(button, "BOTTOMRIGHT"), "anchored by its bottom right corner")
    eq(args[2], AuctionHouseFrame, "on the auction house window")
    eq(args[3], "TOPRIGHT", "its top right corner")
    return args[4], args[5]
end

-- A press, a Shift drag to (right, bottom) on the screen, the release; `click` also sends the click after it.
local function drag(button, right, bottom, click)
    shift_down = true
    button.scripts.OnMouseDown(button, "LeftButton")
    button.scripts.OnDragStart(button, "LeftButton")
    button.moved_to = { right, bottom }
    button.scripts.OnDragStop(button)
    button.scripts.OnMouseUp(button, "LeftButton")
    if click then
        button.scripts.OnClick(button, "LeftButton")
    end
    shift_down = false
end

local function press(button)
    button.scripts.OnMouseDown(button, "LeftButton")
    button.scripts.OnMouseUp(button, "LeftButton")
    button.scripts.OnClick(button, "LeftButton")
end

local function hover(button)
    tooltip_lines = {}
    button.scripts.OnEnter(button)
    return tooltip_lines
end

test("shown by default at its place of 1.9.0, movable, not clamped there", function()
    eq(ns.db.settings.auctionButton, true, "on by default")
    eq(ns.db.auctionButtonPos, nil, "no place saved")
    fire("AUCTION_HOUSE_SHOW")
    local button = assert(auctionButton(), "made at the first opening")
    eq(button:IsShown(), true, "shown")
    local x, y = place(button)
    eq(x .. " " .. y, "-24 2", "the default place")
    eq(button.movable, true, "movable")
    eq(button.clamped, false, "not clamped at the default place, as in 1.9.0")
    eq(button.dragButtons, nil, "no drag registered before a press")
    eq(button:GetFrameLevel(), AuctionHouseFrame:GetFrameLevel() + 100, "above the window's own panels")
end)

test("the switch hides and shows it at once with the auction house open; only this button", function()
    local button = auctionButton()
    setting(false)
    eq(button:IsShown(), false, "hidden at once")
    fire("AUCTION_HOUSE_SHOW") -- reopened: the button stays a hidden child of the window
    ns.Fire("AUCTION_STATE")
    eq(button:IsShown(), false, "still hidden after a redraw")
    setting(true)
    eq(button:IsShown(), true, "shown again")
end)

test("a scan running while it is hidden goes on; shown again it has the current text", function()
    local button = auctionButton()
    setting(false)
    local getState, getProgress = ns.Auction.GetState, ns.Auction.GetProgress
    ns.Auction.GetState = function() return "scanning" end
    ns.Auction.GetProgress = function() return 0.3, 3, 10 end
    ns.Fire("AUCTION_STATE")
    eq(button:IsShown(), false, "hidden during the scan")
    setting(true)
    eq(button:IsShown(), true, "shown")
    eq(button.text, (L["Scanning %d/%d"]):format(3, 10), "the scan's progress")
    ns.Auction.GetState, ns.Auction.GetProgress = getState, getProgress
    ns.Fire("AUCTION_STATE")
    eq(button.text, L["Scan fish prices"], "ready again")
end)

test("a plain click scans and does not move it; a drag without Shift does not move it either", function()
    local button = auctionButton()
    scans = 0
    press(button)
    eq(scans, 1, "a scan")
    eq(#button.dragButtons, 0, "a press without Shift registers no drag (a small move keeps the click)")
    shift_down = true
    button.scripts.OnMouseDown(button, "LeftButton")
    shift_down = false
    eq(button.dragButtons[1], "LeftButton", "a press with Shift registers the left button's drag")
    button.scripts.OnMouseDown(button, "LeftButton")
    eq(#button.dragButtons, 0, "and the next plain press clears it")
    button.scripts.OnMouseDown(button, "LeftButton")
    button.scripts.OnDragStart(button, "LeftButton") -- no Shift
    eq(button.moving, nil, "not moved")
    button.moved_to = { 10, 10 }
    button.scripts.OnDragStop(button)
    eq(ns.db.auctionButtonPos, nil, "no place written")
    button.moved_to = nil
    local x, y = place(button)
    eq(x .. " " .. y, "-24 2", "still at its place")
end)

test("a Shift drag moves it, saves the offset from the window's corner and starts no scan", function()
    local button = auctionButton()
    scans = 0
    shift_down = true
    button.scripts.OnMouseDown(button, "LeftButton")
    eq(button.pressedLook, true, "the template's own OnMouseDown still runs (hooked, not replaced)")
    button.scripts.OnDragStart(button, "LeftButton")
    eq(button.moving, true, "moving")
    shift_down = false -- Shift released mid-drag: the drag goes on
    button.moved_to = { 500.4, 999.6 }
    button.scripts.OnDragStop(button)
    button.scripts.OnMouseUp(button, "LeftButton")
    button.scripts.OnClick(button, "LeftButton") -- the click of the drag's press
    eq(button.moving, false, "stopped")
    eq(scans, 0, "no scan")
    local saved = ns.db.auctionButtonPos
    eq(saved[1] .. " " .. saved[2], "-400 20", "whole pixels from the window's top right corner (900, 980)")
    local x, y = place(button)
    eq(x .. " " .. y, "-400 20", "anchored to the window again")
    eq(button:GetRight() .. " " .. button:GetBottom(), "500 1000", "where it was released")
    eq(button.clamped, true, "kept on the screen at a chosen place")
    button.moved_to = nil
    press(button)
    eq(scans, 1, "the next plain click scans")
end)

test("a drag the game sent no click for does not eat the next plain click", function()
    local button = auctionButton()
    scans = 0
    drag(button, 600, 1000, false)
    press(button)
    eq(scans, 1, "the next press scans")
end)

test("a Shift click that moved nothing does nothing", function()
    local button = auctionButton()
    scans = 0
    shift_down = true
    press(button)
    shift_down = false
    eq(scans, 0, "no scan")
    press(button)
    eq(scans, 1, "a plain click after it scans")
end)

test("another mouse button pressed during a Shift drag does not turn the drag's click into a scan", function()
    local button = auctionButton()
    scans = 0
    shift_down = true
    button.scripts.OnMouseDown(button, "LeftButton")
    button.scripts.OnDragStart(button, "LeftButton")
    shift_down = false -- Shift let go mid-drag
    button.scripts.OnMouseDown(button, "RightButton") -- the right button pressed while the left one is held
    eq(button.dragButtons[1], "LeftButton", "the drag stays registered")
    button.moved_to = { 600, 1000 }
    button.scripts.OnDragStop(button)
    button.scripts.OnMouseUp(button, "LeftButton")
    button.scripts.OnClick(button, "LeftButton") -- the click of the drag's press
    eq(scans, 0, "no scan")
    button.moved_to = nil
    press(button)
    eq(scans, 1, "the next plain click scans")
end)

test("Shift counts at the press: let go before a move it drags; held after a plain press it changes nothing", function()
    local button = auctionButton()
    scans = 0
    shift_down = true
    button.scripts.OnMouseDown(button, "LeftButton")
    shift_down = false -- let go before the mouse moved
    button.scripts.OnDragStart(button, "LeftButton")
    eq(button.moving, true, "the Shift press drags")
    button.moved_to = { 600, 1000 }
    button.scripts.OnDragStop(button)
    button.scripts.OnMouseUp(button, "LeftButton")
    button.scripts.OnClick(button, "LeftButton")
    eq(scans, 0, "and does not scan")
    button.moved_to = nil
    shift_down = true
    button.scripts.OnMouseDown(button, "LeftButton")
    shift_down = false
    button.scripts.OnMouseUp(button, "LeftButton")
    button.scripts.OnClick(button, "LeftButton")
    eq(scans, 0, "a Shift press let go before the release does not scan")
    button.scripts.OnMouseDown(button, "LeftButton")
    shift_down = true -- held after a plain press
    button.scripts.OnDragStart(button, "LeftButton")
    eq(button.moving, false, "a plain press does not drag")
    button.scripts.OnMouseUp(button, "LeftButton")
    button.scripts.OnClick(button, "LeftButton")
    shift_down = false
    eq(scans, 1, "a plain press scans, Shift or not at its release")
end)

test("the auction house closing mid-drag ends the drag where the button is; a later OnDragStop does nothing", function()
    local button = auctionButton()
    shift_down = true
    button.scripts.OnMouseDown(button, "LeftButton")
    button.scripts.OnDragStart(button, "LeftButton")
    shift_down = false
    button.moved_to = { 700, 1010 }
    button:Hide() -- the window closed, its child hides
    eq(button.moving, false, "the drag ended")
    local saved = ns.db.auctionButtonPos
    eq(saved[1] .. " " .. saved[2], "-200 30", "the place it had")
    ns.db.auctionButtonPos = { 1, 1 }
    button.scripts.OnDragStop(button)
    eq(ns.db.auctionButtonPos[1], 1, "the OnDragStop after it writes nothing")
    ns.db.auctionButtonPos = saved
    button.moved_to = nil
    button:Show()
end)

test("a window without a valid rectangle mid-drag: no error, nothing written, the last saved place", function()
    local button = auctionButton()
    local saved = ns.db.auctionButtonPos
    shift_down = true
    button.scripts.OnMouseDown(button, "LeftButton")
    button.scripts.OnDragStart(button, "LeftButton")
    shift_down = false
    AuctionHouseFrame.no_rect = true
    button:Hide()
    AuctionHouseFrame.no_rect = nil
    eq(ns.db.auctionButtonPos, saved, "unchanged")
    local x, y = place(button)
    eq(x .. " " .. y, saved[1] .. " " .. saved[2], "at the last saved place")
    button:Show()
end)

test("a Shift drag of a disabled button does not start; a button disabled mid-drag ends the drag", function()
    local button = auctionButton()
    local canScan = ns.Auction.CanScan
    ns.Auction.CanScan = function() return false end
    ns.Fire("AUCTION_STATE")
    eq(button:IsEnabled(), false, "disabled")
    shift_down = true
    button.scripts.OnMouseDown(button, "LeftButton")
    button.scripts.OnDragStart(button, "LeftButton")
    eq(button.moving == true, false, "no drag while disabled")
    ns.Auction.CanScan = canScan
    ns.Fire("AUCTION_STATE")
    local saved = ns.db.auctionButtonPos
    button.scripts.OnMouseDown(button, "LeftButton")
    button.scripts.OnDragStart(button, "LeftButton")
    shift_down = false
    eq(button.moving, true, "a drag while usable")
    button.moved_to = { 800, 1000 }
    ns.Auction.CanScan = function() return false end
    ns.Fire("AUCTION_STATE") -- e.g. a scan started from elsewhere
    eq(button.moving, false, "the drag ended when it was disabled")
    eq(ns.db.auctionButtonPos[1] .. " " .. ns.db.auctionButtonPos[2], "-100 20", "the place it had")
    button.scripts.OnDragStop(button)
    ns.Auction.CanScan = canScan
    ns.Fire("AUCTION_STATE")
    button.moved_to = nil
    ns.db.auctionButtonPos = saved
    ns.AuctionButton.ResetPosition()
end)

test("a drag dropped back at the default place saves no place and leaves the button unclamped", function()
    local button = auctionButton()
    local defaultRight, defaultBottom = button:GetRight(), button:GetBottom()
    drag(button, 600, 1000, true)
    eq(button.clamped, true, "a chosen place is clamped")
    drag(button, defaultRight, defaultBottom, true)
    eq(ns.db.auctionButtonPos, nil, "no place saved")
    eq(button.clamped, false, "unclamped, as in 1.9.0")
end)

test("a saved value that is not a place reads as the default", function()
    local button = auctionButton()
    for _, value in ipairs({ "x", { 5 }, { 0 / 0, 0 }, { 0, -1 / 0 }, { "1", 2 } }) do
        -- A drag over a window without a rectangle writes nothing and places the button by the saved value.
        ns.db.auctionButtonPos = value
        shift_down = true
        button.scripts.OnMouseDown(button, "LeftButton")
        button.scripts.OnDragStart(button, "LeftButton")
        shift_down = false
        AuctionHouseFrame.no_rect = true
        button.scripts.OnDragStop(button)
        AuctionHouseFrame.no_rect = nil
        local x, y = place(button)
        eq(x .. " " .. y, "-24 2", "the default for " .. tostring(value))
    end
end)

test("a wide UI's offset in the thousands is a place", function()
    local button = auctionButton()
    drag(button, 6000, 1000, true)
    eq(ns.db.auctionButtonPos[1], 5100, "saved")
    local x = place(button)
    eq(x, 5100, "kept, not read as damaged")
end)

test("Reset position puts it back at once with the auction house open", function()
    local button = auctionButton()
    drag(button, 500, 1000, true)
    local x = place(button)
    eq(x, -400, "moved")
    ns.AuctionButton.ResetPosition()
    eq(ns.db.auctionButtonPos, nil, "the place forgotten")
    local x2, y2 = place(button)
    eq(x2 .. " " .. y2, "-24 2", "back at the default place")
    eq(button.clamped, false, "not clamped there")
end)

test("the tooltip names the Shift drag, under the reason a scan cannot start", function()
    local button = auctionButton()
    ns.SetReason(button, nil)
    local lines = hover(button)
    eq(table.concat(lines, "|"), L["Scan fish prices"] .. "|" .. HINT, "its text as the title, the hint under it")
    ns.SetReason(button, "why not")
    eq(table.concat(tooltip_lines, "|"), "why not|" .. HINT, "the reason first, the hint kept while hovered")
    button.scripts.OnLeave(button)
    -- No hint while a scan cannot start (the button disabled): whether a disabled button drags is not known (V116).
    local canScan = ns.Auction.CanScan
    ns.Auction.CanScan = function() return false end
    ns.Fire("AUCTION_STATE")
    eq(button.hint, nil, "no hint while disabled")
    lines = hover(button)
    eq(table.concat(lines, "|"), ns.Auction.WhyNot() or "", "the reason alone")
    button.scripts.OnLeave(button)
    ns.Auction.CanScan = canScan
    button.mouse_over = true -- the pointer rests on it as the scan ends: the tooltip comes without a new hover
    tooltip_lines, tooltip_shown = {}, false
    ns.Fire("AUCTION_STATE")
    button.mouse_over = nil
    eq(button.hint, HINT, "the hint is back once a scan can start")
    eq(tooltip_shown, true, "the tooltip shows")
    eq(table.concat(tooltip_lines, "|"), L["Scan fish prices"] .. "|" .. HINT, "with the hint")
    button.scripts.OnLeave(button)
end)

test("a frame over the button keeps its own tooltip when the scan ends", function()
    local button = auctionButton()
    local canScan = ns.Auction.CanScan
    ns.Auction.CanScan = function() return false end
    ns.Fire("AUCTION_STATE")
    ns.Auction.CanScan = canScan
    -- The pointer is in the button's rectangle, but another addon's frame over it is the motion focus.
    button.IsMouseOver = function() return true end
    button.mouse_over = nil
    local other = CreateFrame("Frame")
    GameTooltip:SetOwner(other, "ANCHOR_RIGHT") -- that frame shows its own tooltip
    tooltip_lines, tooltip_shown = { "other" }, true
    ns.Fire("AUCTION_STATE")
    button.IsMouseOver = nil
    eq(GameTooltip:GetOwner(), other, "the other frame keeps the tooltip")
    eq(table.concat(tooltip_lines, "|"), "other", "with its lines")
    eq(button.hint, HINT, "the hint is back once a scan can start")
    GameTooltip:Hide()
end)

test("with Auctionator's prices it is hidden whatever the switch; shown by the switch once they are off", function()
    local button = auctionButton()
    Auctionator = { API = { v1 = {
        GetAuctionPriceByItemID = function() return nil end,
        RegisterForDBUpdate = function() end,
    } } }
    ns.Prices.SetAuctionator(false)
    ns.Prices.SetAuctionator(true)
    eq(ns.Prices.UsesAuctionator(), true, "in use")
    eq(button:IsShown(), false, "hidden with the switch on")
    eq(ns.db.settings.auctionButton, true, "the switch keeps its value")
    ns.Prices.SetAuctionator(false)
    eq(button:IsShown(), true, "shown by the switch")
    setting(false)
    eq(button:IsShown(), false, "and hidden by it")
    setting(true)
    Auctionator = nil
end)

ns.Auction.Scan = scan
