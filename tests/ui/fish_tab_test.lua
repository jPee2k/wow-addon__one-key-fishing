-- UI/AuctionTab.lua: the "Fish" tab at the end of the auction house's tab row and its panel
-- (specs/038-auction-scan-button). The real LibStub and LibAHTab of the TOC make the tab; tests/wow.lua's
-- AuctionHouseFrame stands in for the game's window (its tabs, display modes and title). User Story 1: the tab, the
-- panel, the scan from it (FR-001 to FR-004, FR-010); User Story 2: the setting (FR-006); User Story 3: Auctionator's
-- prices (FR-009); the edge case "The tab cannot be made". Several loads in one file, each as a /reload.

local ID = "OneKeyFishing"

load_addon()
ns.Auction.SetItemSource(nil)
ns.db.fishedItems = { [90001] = true } -- one item to scan

local L = ns.L

local function Lib()
    return assert(LibStub("LibAHTab-1-0", true), "the library loaded from the TOC")
end

-- Whether the library made the tab of that ID (DoesIDExist answers nil while it has made no tab at all).
local function Made(id)
    return Lib():DoesIDExist(id) and true or false
end

local function Tab()
    local lib = Lib()
    return lib:DoesIDExist(ID) and lib:GetButton(ID) or nil
end

local function Panel()
    return assert(Tab(), "the tab").frameRef
end

local function TabCalls()
    local found = {}
    for _, call in ipairs(panel_tabs) do
        if call[1] == "SetNumTabs" or call[1] == "SetTab" then
            table.insert(found, call[1])
        end
    end
    return table.concat(found, ",")
end

local function hover(button)
    tooltip_lines = {}
    button.scripts.OnEnter(button)
    local text = table.concat(tooltip_lines, "\n")
    button.scripts.OnLeave(button)
    return text
end

local function shown_buy()
    return AuctionHouseFrame.BrowseResultsFrame:IsShown() and AuctionHouseFrame.Tabs[1].selected == true
end

-- Another addon that makes its own tab with the same library, in its own handler of the interaction event.
local other = CreateFrame("Frame")
other:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
other:SetScript("OnEvent", function()
    local lib = Lib()
    if not lib:DoesIDExist("Other") then
        lib:CreateTab("Other", CreateFrame("Frame", nil, AuctionHouseFrame), "Other")
    end
end)

---------------------------------------------------------------------------
-- User Story 1: the tab
---------------------------------------------------------------------------
test("no tab before the auction house first opens; the window opens on Buy", function()
    eq(Made(ID), false, "no tab yet")
    open_auction_house()
    eq(shown_buy(), true, "Buy")
    eq(Made(ID), false, "not in the event's own handler: one frame later")
end)

test("one frame later the tab \"Fish\" is the last of the row, after the other addon's, its panel hidden", function()
    advance(0)
    local tab = assert(Tab(), "made")
    eq(tab.text, L["Fish"], "named Fish, translated")
    eq(tab:IsShown(), true, "shown")
    eq(tab.selected, false, "not selected")
    eq(Panel():IsShown(), false, "its panel hidden")
    local otherTab = Lib():GetButton("Other")
    local point = assert(anchor(tab, "TOPLEFT"), "anchored by its top left")
    eq(point[2], otherTab, "after the tab the other addon made in its handler")
    eq(point[3], "TOPRIGHT", "on its right")
    local root = assert(anchor(otherTab, "TOPLEFT"), "the row's first addon tab")[2]
    local rootPoint = assert(anchor(root, "TOPLEFT"), "the library's row")
    eq(rootPoint[2], AuctionHouseFrame.Tabs[3], "after the game's last tab")
    eq(rootPoint[3], "TOPRIGHT", "on its right")
    eq(shown_buy(), true, "still on Buy (FR-004)")
end)

test("a second opening makes no second tab; nothing of the game's tab functions on the window", function()
    close_auction_house()
    open_auction_house()
    advance(0)
    eq(#Lib().internalState.Tabs, 2, "the other addon's tab and Fish")
    eq(#AuctionHouseFrame.Tabs, 3, "the window's own tabs untouched")
    eq(TabCalls(), "", "no PanelTemplates_SetNumTabs / SetTab")
    eq(#take_errors(), 0, "no error")
end)

---------------------------------------------------------------------------
-- User Story 1: the panel (FR-002, FR-004)
---------------------------------------------------------------------------
local selects = 0
do
    local lib = Lib()
    local select = lib.SetSelected
    lib.SetSelected = function(...)
        selects = selects + 1
        return select(...)
    end
end

local function clickFish()
    local tab = Tab()
    tab.scripts.OnClick(tab, "LeftButton")
end

test("a click on the tab hides the game's views, shows the panel, selects the tab and sets the title", function()
    clickFish()
    eq(selects, 1, "through the library")
    local panel = Panel()
    eq(#AuctionHouseFrame.modesSet[#AuctionHouseFrame.modesSet], 0, "the game's views hidden (an empty mode)")
    eq(AuctionHouseFrame.BrowseResultsFrame:IsShown(), false, "Buy's list hidden")
    eq(panel:IsShown(), true, "the panel")
    eq(panel:IsVisible(), true, "visible in the window")
    eq(Tab().selected, true, "the tab selected")
    for i, tab in ipairs(AuctionHouseFrame.Tabs) do
        eq(tab.selected, false, "the game's tab " .. i .. " deselected")
    end
    eq(AuctionHouseFrame.title, "OneKeyFishing", "the title is the addon's name")
end)

test("the panel lies inside the window below its title, above the money frame", function()
    local panel = Panel()
    eq(panel.parent, AuctionHouseFrame, "a child of the window")
    local top = assert(anchor(panel, "TOPLEFT"), "its top left")
    eq(top[2], AuctionHouseFrame, "on the window")
    eq(top[4] .. " " .. top[5], "5 -42", "the Auctions view's area")
    local bottom = assert(anchor(panel, "BOTTOMRIGHT"), "its bottom right")
    eq(bottom[4] .. " " .. bottom[5], "0 27", "above the money frame")
end)

test("a game tab gives its view back and hides the panel", function()
    local buy = AuctionHouseFrame.Tabs[1]
    buy.scripts.OnClick(buy, "LeftButton")
    eq(shown_buy(), true, "Buy again")
    eq(Panel():IsShown(), false, "the panel hidden")
    eq(Tab().selected, false, "the tab deselected")
end)

test("the auction house reopens on Buy, also after it closed with the Fish tab selected", function()
    clickFish()
    close_auction_house()
    open_auction_house()
    advance(0)
    eq(shown_buy(), true, "Buy")
    eq(Panel():IsShown(), false, "the panel hidden")
    eq(Tab().selected, false, "the tab not selected")
end)

test("the addon never selects its tab by itself", function()
    local before = selects
    close_auction_house()
    open_auction_house()
    advance(0)
    ns.Fire("SETTINGS_CHANGED", "auctionTab")
    ns.Fire("PRICES_CHANGED")
    ns.Fire("AUCTION_STATE")
    eq(selects, before, "no SetSelected")
end)

---------------------------------------------------------------------------
-- User Story 1: the panel's scan (FR-003)
---------------------------------------------------------------------------
local function stall()
    auction_ready = false
    fire("AUCTION_HOUSE_THROTTLED_MESSAGE_SENT")
    advance(10.5)
    assert(ns.Auction.GetState() == "stalled", "stalled")
end

local function unstall()
    auction_ready = true
    fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
end

test("the panel: the scan button, the status, the source with the last scan and the counts", function()
    clickFish()
    local panel = Panel()
    local button = assert(find_frame(L["Scan fish prices"], panel), "the scan button")
    eq(button:IsShown(), true, "shown")
    eq(button:IsEnabled(), true, "usable: the auction house answers")
    eq(panel.status.text, "", "no status while a scan can start")
    eq(panel.source.text, ns.PriceSourceText(), "the source line of the Auction prices page")
    eq(panel.counts.text, ns.CatchCountsText(), "its counts line")
    local top = assert(anchor(button, "TOPLEFT"), "laid out from the top left")
    eq(top[2], panel, "of the panel")
    eq(top[4] .. " " .. top[5], "16 -16", "with the settings pages' padding")
end)

test("a click on the button scans; the status follows the progress", function()
    local panel = Panel()
    local button = find_frame(L["Scan fish prices"], panel)
    button.scripts.OnClick(button, "LeftButton")
    eq(ns.Auction.GetState(), "scanning", "the scan started")
    eq(panel.status.text, (L["Scanning %d/%d"]):format(0, 1), "the progress")
    eq(button.text, L["Scan fish prices"], "the button keeps its text")
    eq(button:IsEnabled(), false, "no second scan")
end)

test("stalled: the status says so and the button's tooltip says why", function()
    stall()
    local panel = Panel()
    local button = find_frame(L["Scan fish prices"], panel)
    eq(panel.status.text, L["Auction house not answering"], "the status")
    eq(button:IsEnabled(), false, "disabled")
    assert(hover(button):find(ns.Auction.WhyNot(), 1, true), "the reason on hover")
    unstall()
    eq(panel.status.text, "", "ready again")
    eq(button:IsEnabled(), true, "usable again")
end)

test("a reason a scan cannot start is the status line", function()
    local panel = Panel()
    local whyNot, canScan = ns.Auction.WhyNot, ns.Auction.CanScan
    ns.Auction.WhyNot = function() return "why not" end
    ns.Auction.CanScan = function() return false end
    ns.Fire("AUCTION_STATE")
    ns.Auction.WhyNot, ns.Auction.CanScan = whyNot, canScan
    eq(panel.status.text, "why not", "the reason")
    eq(find_frame(L["Scan fish prices"], panel):IsEnabled(), false, "the button disabled")
    ns.Fire("AUCTION_STATE")
    eq(panel.status.text, "", "gone with the reason")
end)

test("the source and the counts follow PRICES_CHANGED while shown", function()
    local panel = Panel()
    ns.db.prices[90001] = { price = 300, quantity = 20, lots = 5, time = 1700000000 }
    ns.Fire("PRICES_CHANGED")
    eq(panel.source.text,
        (L["Prices come from the addon's own scan (last scan %s)."]):format(ns.FormatDateTime(1700000000)),
        "the last scan's time")
    eq(panel.counts.text, ns.CatchCountsText(), "the counts")
    ns.db.prices[90001] = nil
    ns.Fire("PRICES_CHANGED")
end)

-- Code review of 2026-12-09 (FR-003: the page's summary): the counts follow the catches and the item data the client
-- loads later, as on the "Auction prices" page (spec 031 FR-006, FR-007), once a second while shown.
test("while shown the counts follow a reset and the item data of a catch that arrives later", function()
    local panel = Panel()
    local LATE = 6308
    item_info_missing[LATE] = true
    ns.Stats.GetTotal().items[LATE] = 1
    ns.Fire("PRICES_CHANGED") -- drawn with the item's data missing
    local before = panel.counts.text
    item_info_missing[LATE] = nil
    item_prices[LATE] = 10
    local calls, count = 0, ns.Prices.CountSources
    ns.Prices.CountSources = function()
        calls = calls + 1
        return count()
    end
    fire("GET_ITEM_INFO_RECEIVED", LATE, true)
    fire("GET_ITEM_INFO_RECEIVED", LATE, true)
    eq(calls, 0, "no count for each arrival")
    tick(panel, 1.1)
    ns.Prices.CountSources = count
    eq(calls, 1, "one count on the next second")
    eq(panel.counts.text, ns.CatchCountsText(), "the counts follow its data")
    assert(panel.counts.text ~= before, "they changed: " .. before)
    ns.Stats.ResetAll()
    tick(panel, 1.1)
    eq(panel.counts.text, ns.CatchCountsText(), "the counts after a reset")
    eq(ns.Prices.CountSources().vendor, 0, "nothing left to count")
end)

test("a scan started elsewhere while the panel is hidden shows when the panel is shown again", function()
    local panel = Panel()
    local buy = AuctionHouseFrame.Tabs[1]
    buy.scripts.OnClick(buy, "LeftButton")
    ns.db.fishedItems = { [90002] = true } -- the stalled test's item is remembered as unanswered
    SlashCmdList.ONEKEYFISHING("scan")
    eq(ns.Auction.GetState(), "scanning", "/okf scan started one")
    eq(panel.status.text, "", "not drawn while hidden")
    clickFish()
    eq(panel.status.text, (L["Scanning %d/%d"]):format(0, 1), "the current progress")
    auction_run(10)
    eq(ns.Auction.GetState(), "ready", "the scan ended")
    eq(panel.status.text, "", "the status follows")
    eq(panel.source.text, ns.PriceSourceText(), "and the source line with the new scan time")
end)

---------------------------------------------------------------------------
-- User Story 2: the setting, with a made tab (FR-006)
---------------------------------------------------------------------------
local function setTab(on)
    ns.db.settings.auctionTab = on
    ns.Fire("SETTINGS_CHANGED", "auctionTab")
end

test("the setting off: the made tab hides at the next opening; on again: it shows", function()
    local buy = AuctionHouseFrame.Tabs[1]
    buy.scripts.OnClick(buy, "LeftButton")
    close_auction_house()
    setTab(false)
    open_auction_house()
    advance(0)
    eq(Tab():IsShown(), false, "hidden")
    eq(#Lib().internalState.Tabs, 2, "not made again")
    close_auction_house()
    setTab(true)
    open_auction_house()
    advance(0)
    eq(Tab():IsShown(), true, "shown")
end)

test("the setting switched with the auction house open hides or shows the tab at once", function()
    setTab(false)
    eq(Tab():IsShown(), false, "hidden at once")
    setTab(true)
    eq(Tab():IsShown(), true, "shown at once")
end)

test("the setting off with the Fish panel shown: the tab stays until the player leaves it; no view changed", function()
    clickFish()
    local modes = #AuctionHouseFrame.modesSet
    setTab(false)
    eq(Tab():IsShown(), true, "the tab stays while its panel shows")
    eq(Panel():IsVisible(), true, "the panel stays")
    eq(#AuctionHouseFrame.modesSet, modes, "the addon changed no view (SetDisplayMode taints the bags)")
    clickFish() -- the tab clicked again: the library hides every panel first, then shows this one
    advance(0)
    eq(Tab():IsShown(), true, "the tab stays with its panel shown again")
    eq(Panel():IsVisible(), true, "the panel shows")
    local buy = AuctionHouseFrame.Tabs[1]
    buy.scripts.OnClick(buy, "LeftButton")
    advance(0)
    eq(Tab():IsShown(), false, "hidden once the player picked Buy")
    setTab(true)
    eq(Tab():IsShown(), true, "back")
end)

---------------------------------------------------------------------------
-- User Story 3: Auctionator's prices, with a made tab (FR-009, the spec's first edge case)
---------------------------------------------------------------------------
local auctionator = { prices = {} }
auctionator.API = { v1 = {
    GetAuctionPriceByItemID = function(_, itemID) return auctionator.prices[itemID] end,
    RegisterForDBUpdate = function() end,
} }

test("Auctionator's prices on with the Fish panel shown: the tab stays until the player leaves it", function()
    clickFish()
    eq(Panel():IsVisible(), true, "the panel shows")
    local modes = #AuctionHouseFrame.modesSet
    Auctionator = auctionator
    ns.Prices.SetAuctionator(false)
    ns.Prices.SetAuctionator(true)
    eq(ns.Prices.UsesAuctionator(), true, "Auctionator's prices in use")
    eq(Tab():IsShown(), true, "the tab stays while its panel shows")
    eq(Panel():IsVisible(), true, "the panel stays")
    eq(Panel().scanButton:IsShown(), false, "with no scan button: no scan with Auctionator's prices")
    eq(Panel().status.text, "", "no status: the source line says the prices come from Auctionator")
    eq(Panel().source.text, ns.PriceSourceText(), "the source line")
    eq(#AuctionHouseFrame.modesSet, modes, "the addon changed no view")
    local sell = AuctionHouseFrame.Tabs[2]
    sell.scripts.OnClick(sell, "LeftButton")
    advance(0)
    eq(Tab():IsShown(), false, "hidden once the player picked another tab")
    close_auction_house()
    open_auction_house()
    advance(0)
    eq(Tab():IsShown(), false, "hidden at the next opening too, whatever the setting")
end)

test("Auctionator failing: PRICES_CHANGED shows the tab again", function()
    auctionator.API.v1.GetAuctionPriceByItemID = function() error("broken") end
    ns.Prices.Get(90001)
    eq(#take_errors(), 1, "the failure, handed on once")
    advance(0.1) -- its PRICES_CHANGED
    eq(ns.Prices.UsesAuctionator(), false, "the own scan again")
    eq(Tab():IsShown(), true, "the tab is back")
    eq(shown_buy(), true, "the window stays on Buy")
    close_auction_house()
    Auctionator = nil
end)

---------------------------------------------------------------------------
-- A /reload: the libraries load anew (User Story 2: the saved setting off)
---------------------------------------------------------------------------
test("a /reload starts with no tab; with the setting saved off the opening makes none", function()
    OneKeyFishingDB.settings.auctionTab = false
    login_with(OneKeyFishingDB, OneKeyFishingCharDB, false, true)
    ns.Auction.SetItemSource(nil)
    eq(Lib().internalState, nil, "a new library instance, no tab of any addon")
    -- Before any tab exists the library's GetButton raises an error: the addon must not ask it.
    ns.Fire("SETTINGS_CHANGED", "auctionTab")
    ns.Fire("PRICES_CHANGED")
    eq(#take_errors(), 0, "no error before any tab exists")
    open_auction_house()
    advance(0)
    eq(Made(ID), false, "no Fish tab")
    eq(Made("Other"), true, "the other addon's tab is there")
    eq(#take_errors(), 0, "no error")
end)

test("the setting on again: the tab at the next opening", function()
    close_auction_house()
    ns.db.settings.auctionTab = true
    ns.Fire("SETTINGS_CHANGED", "auctionTab")
    eq(Made(ID), false, "not made while closed")
    open_auction_house()
    advance(0)
    eq(assert(Tab(), "made"):IsShown(), true, "shown")
    close_auction_house()
end)

---------------------------------------------------------------------------
-- A /reload with Auctionator's prices in use (User Story 3)
---------------------------------------------------------------------------
test("with Auctionator's prices no tab is made; once they fail it is made at the next opening", function()
    auctionator.API.v1.GetAuctionPriceByItemID = function(_, itemID) return auctionator.prices[itemID] end
    Auctionator = auctionator
    login_with(OneKeyFishingDB, OneKeyFishingCharDB, false, true)
    ns.Auction.SetItemSource(nil)
    eq(ns.Prices.UsesAuctionator(), true, "in use")
    open_auction_house()
    advance(0)
    eq(Made(ID), false, "no Fish tab")
    auctionator.API.v1.GetAuctionPriceByItemID = function() error("broken") end
    ns.Prices.Get(90001)
    eq(#take_errors(), 1, "the failure")
    advance(0.1)
    eq(Made(ID), false, "not made in the middle of an opening")
    close_auction_house()
    open_auction_house()
    advance(0)
    eq(assert(Tab(), "made at the next opening"):IsShown(), true, "shown")
    close_auction_house()
    Auctionator = nil
end)

---------------------------------------------------------------------------
-- The tab cannot be made (the spec's edge case)
---------------------------------------------------------------------------
test("a library that raises an error: an entry in the error log, no tab, the scan elsewhere still works", function()
    login_with(OneKeyFishingDB, OneKeyFishingCharDB, false, true)
    ns.Auction.SetItemSource(nil)
    ns.db.fishedItems = { [90003] = true }
    local lib = Lib()
    local create = lib.CreateTab
    lib.CreateTab = function(self, id, ...) -- the library's own assert, for the addon's tab only
        assert(id ~= ID, "attachedFrame should be a frame")
        return create(self, id, ...)
    end
    wipe(ns.GetErrors())
    open_auction_house()
    advance(0)
    eq(#take_errors(), 1, "the error, handed on")
    eq(#ns.GetErrors(), 1, "an entry in the error log of /okf debug")
    assert(ns.GetErrors()[1].message:find("attachedFrame should be a frame", 1, true), ns.GetErrors()[1].message)
    eq(Made(ID), false, "no tab")
    local button = assert(find_frame(L["Scan fish prices"], AuctionHouseFrame), "the panel made before the call")
    eq(button:IsVisible(), false, "no panel over the Buy view")
    eq(shown_buy(), true, "Buy shows")
    close_auction_house()
    open_auction_house()
    advance(0)
    eq(#take_errors(), 0, "not tried again at every opening")
    ns.StatsFrame.Toggle()
    local statsScan = assert(find_frame(L["Scan auction prices"], _G.OneKeyFishingStatsFrame), "the statistics button")
    statsScan.scripts.OnClick(statsScan, "LeftButton")
    eq(ns.Auction.GetState(), "scanning", "the statistics window's button scans")
end)
