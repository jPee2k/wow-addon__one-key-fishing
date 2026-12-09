-- The scan buttons and the scan command follow one state (specs/018-auction-scan, User Story 3, FR-014): the button
-- of the auction house's Fish tab (specs/038-auction-scan-button), the statistics window's, the minimap menu's entry
-- and /okf scan. The settings page has none: opening the settings closes the auction house window.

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

-- The Fish tab's panel, shown by a click on the tab (the library's own button).
local function fishPanel()
    local tab = assert(LibStub("LibAHTab-1-0"):GetButton("OneKeyFishing"), "the Fish tab")
    tab.scripts.OnClick(tab, "LeftButton")
    return tab.frameRef
end

-- The player leaves the Fish panel (a tab that must hide while its panel shows stays until then).
local function leaveFish()
    local buy = AuctionHouseFrame.Tabs[1]
    buy.scripts.OnClick(buy, "LeftButton")
    advance(0) -- the panel's OnHide applies the rule a frame later
end

local function fishPanelButton()
    return find_frame(L["Scan fish prices"], AuctionHouseFrame)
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
    open_auction_house()
    advance(0) -- the Fish tab is made a frame later
    fishPanel()
    eq(statsScan:IsEnabled(), true, "statistics")
    eq(minimapEntry().enabled, nil, "minimap entry not disabled")
    local button = assert(fishPanelButton(), "the Fish tab's button")
    eq(button.text, L["Scan fish prices"], "its text")
    eq(button:IsEnabled(), true, "enabled")
end)

test("scanning: everything disabled, the Fish tab counts", function()
    ns.Auction.Scan()
    eq(statsScan:IsEnabled(), false, "statistics")
    eq(fishPanelButton():IsEnabled(), false, "the Fish tab's button disabled")
    eq(fishPanel().status.text, (L["Scanning %d/%d"]):format(0, 1), "its status line counts")
end)

test("stalled: everything disabled and says why", function()
    stall()
    eq(statsScan:IsEnabled(), false, "statistics")
    assert(hover(statsScan):find(WHY_STALLED, 1, true), "the statistics button's tooltip")
    local entry = minimapEntry()
    eq(entry.text, NOT_ANSWERING, "minimap entry text")
    eq(entry.enabled, false, "minimap entry disabled")
    local button = fishPanelButton()
    eq(fishPanel().status.text, NOT_ANSWERING, "the Fish tab's status line")
    eq(button:IsEnabled(), false, "its button disabled")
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
    eq(fishPanelButton():IsEnabled(), true, "the Fish tab's button")
    eq(fishPanel().status.text, "", "its status line empty")
end)

-- Kept from the first design's review (spec 038): a pointer resting on a scan button as a scan ends gets the tooltip
-- without a new hover; a frame of another addon over the button keeps its own.
test("a pointer resting on the statistics button gets its reason when one appears", function()
    ns.SetReason(statsScan, nil)
    tooltip_lines, tooltip_shown = {}, false
    statsScan.mouse_over = true -- the motion focus: the pointer rests on it, no frame above it
    ns.SetReason(statsScan, "why not")
    statsScan.mouse_over = nil
    eq(tooltip_shown, true, "the tooltip shows")
    eq(GameTooltip:GetOwner(), statsScan, "the button's")
    eq(table.concat(tooltip_lines, "|"), "why not", "the reason alone")
    statsScan.scripts.OnLeave(statsScan)
    ns.SetReason(statsScan, nil)
end)

test("a frame over the statistics button keeps its own tooltip when a reason appears", function()
    statsScan.IsMouseOver = function() return true end -- in its rectangle, but another frame is the motion focus
    statsScan.mouse_over = nil
    local other = CreateFrame("Frame")
    GameTooltip:SetOwner(other, "ANCHOR_RIGHT")
    tooltip_lines, tooltip_shown = { "other" }, true
    ns.SetReason(statsScan, "why not")
    statsScan.IsMouseOver = nil
    eq(GameTooltip:GetOwner(), other, "the other frame keeps the tooltip")
    eq(table.concat(tooltip_lines, "|"), "other", "with its lines")
    GameTooltip:Hide()
    ns.SetReason(statsScan, nil)
end)

-- Spec 038 FR-008: the Fish tab's setting leaves the statistics window's button, the minimap entry and /okf scan as
-- they are.
test("the Fish tab switched off: the other scan routes start a scan as before", function()
    leaveFish()
    ns.db.settings.auctionTab = false
    ns.Fire("SETTINGS_CHANGED", "auctionTab")
    eq(LibStub("LibAHTab-1-0"):GetButton("OneKeyFishing"):IsShown(), false, "the Fish tab is hidden")
    eq(statsScan:IsShown(), true, "the statistics button is shown")
    eq(statsScan:IsEnabled(), true, "and usable")
    eq(minimapEntry().text, L["Scan auction prices"], "the minimap entry")
    tooltip_lines = {}
    ns.SetReason(statsScan, "why not")
    statsScan.scripts.OnEnter(statsScan)
    eq(table.concat(tooltip_lines, "|"), "why not", "its tooltip is the reason alone")
    statsScan.scripts.OnLeave(statsScan)
    ns.SetReason(statsScan, nil)
    local scan, scans = ns.Auction.Scan, 0
    ns.Auction.Scan = function() scans = scans + 1 end
    SlashCmdList.ONEKEYFISHING("scan")
    eq(scans, 1, "/okf scan runs the scan")
    statsScan.scripts.OnClick(statsScan, "LeftButton")
    eq(scans, 2, "the statistics button runs it")
    local entry = minimapEntry()
    entry.onClick()
    eq(scans, 3, "the minimap entry runs it")
    ns.Auction.Scan = scan
    ns.db.settings.auctionTab = true
    ns.Fire("SETTINGS_CHANGED", "auctionTab")
    eq(LibStub("LibAHTab-1-0"):GetButton("OneKeyFishing"):IsShown(), true, "the Fish tab is back")
end)

-- Auctionator as the price source (specs/019-auctionator-prices, User Story 2). The stub is set after load_addon():
-- its presence is checked at runtime, and these tests need no update notice.
local window = assert(_G.OneKeyFishingStatsFrame, "the statistics window")

test("with Auctionator's prices in use: no scan entry, and /okf scan sends nothing", function()
    local tab = assert(LibStub("LibAHTab-1-0"):GetButton("OneKeyFishing"), "the Fish tab")
    leaveFish()
    Auctionator = { API = { v1 = {
        GetAuctionPriceByItemID = function() return nil end,
        RegisterForDBUpdate = function() end,
    } } }
    ns.Prices.SetAuctionator(false)
    ns.Prices.SetAuctionator(true) -- the windows follow SETTINGS_CHANGED
    tick(window)
    eq(ns.Prices.UsesAuctionator(), true, "in use")
    eq(tab:IsShown(), false, "the Fish tab is hidden")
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
    -- In the game the settings page closed the auction house by now, so the tab's return is seen at its next opening;
    -- here its shown state is read directly.
    eq(LibStub("LibAHTab-1-0"):GetButton("OneKeyFishing"):IsShown(), true, "the Fish tab shown again")
    eq(statsScan:IsShown(), true, "the statistics button is back")
    eq(assert(minimapEntry(), "the minimap entry is back").text, L["Scan auction prices"], "its text")
    ns.db.fishedItems = { [90002] = true } -- the stalled test's item is remembered as unanswered
    chat = {}
    SlashCmdList.ONEKEYFISHING("scan")
    eq(chat_count(L["Prices come from Auctionator."]), 0, "/okf scan no longer refuses")
    eq(ns.Auction.GetState(), "scanning", "a scan started")
    ns.Prices.SetAuctionator(true)
end)
