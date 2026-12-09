-- The scan buttons and the scan command follow one state (specs/018-auction-scan, User Story 3, FR-014): the button
-- above the auction window, the statistics window's, the minimap menu's entry and /okf scan. The settings page
-- has none: opening the settings closes the auction house window.

AuctionHouseFrame = CreateFrame("Frame", "AuctionHouseFrame")
load_addon()
ns.Auction.SetItemSource(nil)
ns.db.fishedItems = { [90001] = true }

local L = ns.L
local WHY_STALLED = L["The auction house does not answer. Log out and back in to bring it back."]
local NOT_ANSWERING = L["Auction house not answering"]

ns.StatsFrame.Toggle()
local statsScan = assert(find_frame(L["Scan auction prices"], _G.OneKeyFishingStatsFrame), "the statistics button")
local page = assert(settings_pages["OneKeyFishing"], "the main settings page")
page:Hide()
page:Show()

local function minimapEntry()
    local button = assert(_G.OneKeyFishingMinimapButton, "the minimap button")
    button.scripts.OnClick(button, "RightButton")
    for _, entry in ipairs(menu_entries) do
        if entry.text == L["Scan auction prices"] or entry.text == NOT_ANSWERING then
            return entry
        end
    end
end

local function auctionButton()
    for _, text in ipairs({ L["Scan fish prices"], NOT_ANSWERING, (L["Scanning %d/%d"]):format(0, 1) }) do
        local button = find_frame(text, AuctionHouseFrame)
        if button then
            return button
        end
    end
end

local function hover(button)
    tooltip_lines = {}
    assert(button.scripts.OnEnter, "the button shows its reason on hover")
    button.scripts.OnEnter(button)
    return table.concat(tooltip_lines, "\n")
end

local function stall()
    auction_ready = false
    fire("AUCTION_HOUSE_THROTTLED_MESSAGE_SENT")
    advance(10.5)
    assert(ns.Auction.GetState() == "stalled", "stalled")
end

test("the settings page has no scan button (the settings close the auction house window)", function()
    eq(find_frame(L["Scan auction prices"], page), nil, "no button")
end)

test("closed: the buttons are disabled and say why", function()
    eq(statsScan:IsEnabled(), false, "statistics")
    assert(hover(statsScan):find(L["Open the auction house first."], 1, true), "the statistics button's tooltip")
    eq(minimapEntry().enabled, false, "minimap entry")
    chat = {}
    SlashCmdList.ONEKEYFISHING("scan")
    eq(chat_count(L["Open the auction house first."]), 1, "/okf scan")
end)

test("open and ready: everything enabled", function()
    fire("AUCTION_HOUSE_SHOW")
    eq(statsScan:IsEnabled(), true, "statistics")
    eq(minimapEntry().enabled, nil, "minimap entry not disabled")
    local button = assert(auctionButton(), "the button above the auction window")
    eq(button.text, L["Scan fish prices"], "its text")
    eq(button:IsEnabled(), true, "enabled")
end)

test("scanning: everything disabled, the button above the auction window counts", function()
    ns.Auction.Scan()
    eq(statsScan:IsEnabled(), false, "statistics")
    local button = auctionButton()
    eq(button.text, (L["Scanning %d/%d"]):format(0, 1), "its text")
    eq(button:IsEnabled(), false, "disabled")
end)

test("stalled: everything disabled and says why", function()
    stall()
    eq(statsScan:IsEnabled(), false, "statistics")
    assert(hover(statsScan):find(WHY_STALLED, 1, true), "the statistics button's tooltip")
    local entry = minimapEntry()
    eq(entry.text, NOT_ANSWERING, "minimap entry text")
    eq(entry.enabled, false, "minimap entry disabled")
    local button = auctionButton()
    eq(button.text, NOT_ANSWERING, "the button above the auction window")
    eq(button:IsEnabled(), false, "disabled")
    assert(hover(button):find(WHY_STALLED, 1, true), "its tooltip")
    chat = {}
    SlashCmdList.ONEKEYFISHING("scan")
    eq(chat_count(WHY_STALLED), 1, "/okf scan")
end)

test("ready again: everything as before, without a reload", function()
    hover(statsScan)
    eq(tooltip_shown, true, "the pointer rests on the statistics button")
    auction_ready = true
    fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
    eq(tooltip_shown, false, "its tooltip with the old reason went away")
    eq(statsScan:IsEnabled(), true, "statistics")
    eq(minimapEntry().text, L["Scan auction prices"], "minimap entry text")
    local button = auctionButton()
    eq(button.text, L["Scan fish prices"], "the button above the auction window")
    eq(button:IsEnabled(), true, "enabled")
end)

-- Spec 038 FR-004: the switch of the auction house button leaves the statistics window's button, the minimap entry
-- and /okf scan as they are; only the auction house button names the Shift drag.
test("the auction house button switched off: the other scan routes are unchanged", function()
    ns.db.settings.auctionButton = false
    ns.Fire("SETTINGS_CHANGED", "auctionButton")
    eq(auctionButton():IsShown(), false, "the auction house button is hidden")
    eq(statsScan:IsShown(), true, "the statistics button is shown")
    eq(statsScan:IsEnabled(), true, "and usable")
    eq(minimapEntry().text, L["Scan auction prices"], "the minimap entry")
    eq(statsScan.hint, nil, "the statistics button has no Shift hint")
    tooltip_lines = {}
    ns.SetReason(statsScan, "why not")
    statsScan.scripts.OnEnter(statsScan)
    eq(table.concat(tooltip_lines, "|"), "why not", "its tooltip is the reason alone")
    statsScan.scripts.OnLeave(statsScan)
    local scan, scans = ns.Auction.Scan, 0
    ns.Auction.Scan = function() scans = scans + 1 end
    SlashCmdList.ONEKEYFISHING("scan")
    ns.Auction.Scan = scan
    eq(scans, 1, "/okf scan still runs the scan")
    ns.db.settings.auctionButton = true
    ns.Fire("SETTINGS_CHANGED", "auctionButton")
    eq(auctionButton():IsShown(), true, "the auction house button is back")
end)

-- Auctionator as the price source (specs/019-auctionator-prices, User Story 2). The stub is set after load_addon():
-- its presence is checked at runtime, and these tests need no update notice.
local window = assert(_G.OneKeyFishingStatsFrame, "the statistics window")

test("with Auctionator's prices in use: no scan entry, and /okf scan sends nothing", function()
    local button = assert(auctionButton(), "the button above the auction window")
    Auctionator = { API = { v1 = {
        GetAuctionPriceByItemID = function() return nil end,
        RegisterForDBUpdate = function() end,
    } } }
    ns.Prices.SetAuctionator(false)
    ns.Prices.SetAuctionator(true) -- the windows follow SETTINGS_CHANGED
    tick(window)
    eq(ns.Prices.UsesAuctionator(), true, "in use")
    eq(button:IsShown(), false, "the button above the auction window is hidden")
    eq(statsScan:IsShown(), false, "the statistics button is hidden")
    eq(minimapEntry(), nil, "no minimap entry")
    eq(ns.Auction.CanScan(), false, "no scan can start")
    local requests = #auction_requests
    chat = {}
    SlashCmdList.ONEKEYFISHING("scan")
    eq(chat_count(L["Prices come from Auctionator."]), 1, "/okf scan answers with one line")
    eq(#chat, 1, "and nothing else")
    advance(2)
    eq(#auction_requests, requests, "no auction request")
    eq(ns.db.settings.auctionPrices, true, "the command changes no switch")
    eq(ns.db.settings.auctionatorPrices, true, "nor the other")
end)

test("the Auctionator switch off: the scan entries and the scan are back, without a reload", function()
    ns.Prices.SetAuctionator(false)
    tick(window)
    eq(ns.Prices.UsesAuctionator(), false, "not in use")
    -- In the game the settings page closed the auction house by now, so the button's return is seen at its next
    -- opening; here its shown state is read directly.
    eq(assert(auctionButton(), "the button above the auction window"):IsShown(), true, "shown again")
    eq(statsScan:IsShown(), true, "the statistics button is back")
    eq(assert(minimapEntry(), "the minimap entry is back").text, L["Scan auction prices"], "its text")
    ns.db.fishedItems = { [90002] = true } -- the stalled test's item is remembered as unanswered
    chat = {}
    SlashCmdList.ONEKEYFISHING("scan")
    eq(chat_count(L["Prices come from Auctionator."]), 0, "/okf scan no longer refuses")
    eq(ns.Auction.GetState(), "scanning", "a scan started")
    ns.Prices.SetAuctionator(true)
end)
