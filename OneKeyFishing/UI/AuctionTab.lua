-- AuctionTab: the "Fish" tab at the end of the auction house's tab row and its panel inside the window
-- (specs/038-auction-scan-button). The tab is made with LibAHTab (Libs/README.md), which keeps its tabs out of the
-- window's own tab list: the game's tab functions on that window taint the player's bags (research R3), so the addon
-- calls none of them and writes nothing into AuctionHouseFrame.Tabs. LibStub shares one LibAHTab with Auctionator, so
-- the two addons' tabs form one row; the TOC loads the addon after Auctionator and the tab is made a frame after the
-- interaction event, so "Fish" lands after Auctionator's tabs (R4). The panel holds the scan button, a status line,
-- the price source with the last scan's time and the catch's counts (the lines of the "Auction prices" page). The tab
-- shows while settings.auctionTab is on and the prices are not from Auctionator; the addon never selects it and never
-- changes the window's view (SetDisplayMode runs PanelTemplates_SetTab, one of those functions): the auction house
-- keeps opening on Buy. The scan itself is Catch/Auction.lua's.
local _, ns = ...
local L = ns.L

local TAB_ID = "OneKeyFishing"
local TITLE = "OneKeyFishing" -- the window's title while the tab is selected: the addon's name, not translated
local PADDING = 16 -- the settings pages' padding
-- The Auctions view's area of the window (Blizzard_AuctionHouseFrame.xml): below the title, above the money frame.
local AREA_LEFT, AREA_TOP, AREA_RIGHT, AREA_BOTTOM = 5, -42, 0, 27

local panel -- the tab's frame, made with the tab
local CountsDrawn -- the panel drew the catch's counts (ns.FollowCatchCounts)
local tried = false -- CreateTab was called this session: a library that failed is not asked again at every opening
local waiting = false -- the tab is made on the next frame

-- The tab is shown: the player wants it and the addon's own scan is offered (none with Auctionator's prices).
local function Wanted()
    return ns.db.settings.auctionTab == true and not ns.Prices.UsesAuctionator()
end

-- LibAHTab through LibStub (the addon's own copies load first in the TOC; another addon's newer one replaces them in
-- place), or nil: then there is no tab.
local function Library()
    return LibStub and LibStub("LibAHTab-1-0", true)
end

-- The library's button of the addon's tab, or nil while it is not made. GetButton raises an error while the library
-- has made no tab of any addon, so DoesIDExist is asked first; a library of another shape fails quietly here (its
-- tab, if any, stays as it is).
local function TabButton()
    local lib = Library()
    if not lib then
        return nil
    end
    local ok, made = pcall(lib.DoesIDExist, lib, TAB_ID)
    if not ok or not made then
        return nil
    end
    local found, tab = pcall(lib.GetButton, lib, TAB_ID)
    return found and tab or nil
end

-- The panel's lines, while it shows (UI/Widgets.lua: the scan button's state and the page's two summary lines).
local function Update()
    if not panel or not panel:IsVisible() then
        return
    end
    ns.UpdateScanButton(panel.scanButton)
    local state = ns.Auction.GetState()
    if state == "scanning" then
        local _, done, total = ns.Auction.GetProgress()
        panel.status:SetText((L["Scanning %d/%d"]):format(done, total))
    elseif state == "stalled" then
        panel.status:SetText(L["Auction house not answering"])
    elseif ns.Auction.IsOffered() then
        panel.status:SetText(ns.Auction.WhyNot() or "")
    else
        panel.status:SetText("") -- no scan with Auctionator's prices: the source line says so
    end
    panel.source:SetText(ns.PriceSourceText())
    panel.counts:SetText(ns.CatchCountsText())
    CountsDrawn()
end

-- The tab shown or hidden by Wanted(). While its panel shows (Auctionator's prices turned on, the setting switched by a
-- /run) the tab stays: hiding it would leave the window without a view, and changing the view from addon code taints
-- the bags. It hides when the panel does (the player picks another tab or closes the window: the panel's OnHide, a
-- frame later, since a click on the tab itself hides every library panel before it shows this one again).
local function Apply()
    local tab = TabButton()
    if not tab then
        return
    end
    local wanted = Wanted()
    if not wanted and panel and panel:IsVisible() then
        return
    end
    tab:SetShown(wanted)
end

local function ApplySafe()
    ns.Safe("AuctionTab", Apply)
end

local function CreatePanel()
    panel = CreateFrame("Frame", nil, AuctionHouseFrame)
    panel:SetPoint("TOPLEFT", AuctionHouseFrame, "TOPLEFT", AREA_LEFT, AREA_TOP)
    panel:SetPoint("BOTTOMRIGHT", AuctionHouseFrame, "BOTTOMRIGHT", AREA_RIGHT, AREA_BOTTOM)
    panel.scanButton = ns.CreateButton(panel, L["Scan fish prices"], 150, function()
        ns.Auction.Scan()
    end)
    panel.scanButton:SetPoint("TOPLEFT", panel, "TOPLEFT", PADDING, -PADDING)
    panel.status = ns.CreateText(panel, "GameFontHighlight")
    panel.status:SetPoint("TOPLEFT", panel.scanButton, "BOTTOMLEFT", 0, -10)
    panel.status:SetWidth(540)
    panel.source = ns.CreateText(panel, "GameFontHighlight")
    panel.source:SetPoint("TOPLEFT", panel.status, "BOTTOMLEFT", 0, -16)
    panel.source:SetWidth(540)
    panel.counts = ns.CreateText(panel, "GameFontHighlight")
    panel.counts:SetPoint("TOPLEFT", panel.source, "BOTTOMLEFT", 0, -8)
    panel.counts:SetWidth(540)
    panel:SetScript("OnShow", Update)
    -- While shown, the counts follow the catches and the item data the client loads later, as on the page.
    CountsDrawn = ns.FollowCatchCounts(panel, Update)
    panel:SetScript("OnHide", function()
        C_Timer.After(0, ApplySafe)
    end)
    -- Hidden until the library's tab shows it: a CreateTab that fails leaves no panel over the Buy view.
    panel:Hide()
end

-- Makes the tab and its panel, once a session and only while wanted (never a hidden tab in the row before another
-- addon's, research R4). Run through ns.Safe (a timer's callback is outside the message bus' guard): the library
-- asserts what it is given and that the window exists, so an error goes to the error log of /okf debug and leaves no
-- tab; the scan stays in the statistics window, the minimap menu and /okf scan. A tab hidden later (the setting off,
-- Auctionator's prices) keeps its place: a tab another addon makes after it then follows a gap (the spec's last edge
-- case, accepted: addons make their tabs at the first opening).
local function Make()
    waiting = false
    local lib = Library()
    if tried or not lib or not AuctionHouseFrame or not Wanted() or TabButton() then
        Apply()
        return
    end
    tried = true
    if not panel then
        CreatePanel()
    end
    -- VERIFY(V119): LibAHTab's SetSelected (the tab's click) hides the game's views, shows this panel and sets the
    -- title; a game tab brings its view back and hides the panel; using the tab leaves no taint (bags, selling and a
    -- fight after a reopening raise no blocked action)
    lib:CreateTab(TAB_ID, panel, L["Fish"], TITLE)
end

local function MakeSafe()
    ns.Safe("AuctionTab", Make)
end

ns.RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", function(_, kind)
    local types = Enum.PlayerInteractionType
    if not types or kind ~= types.Auctioneer then
        return
    end
    if TabButton() then
        Apply()
    elseif not tried and not waiting and Wanted() then
        waiting = true
        -- VERIFY(V118): made one frame after the interaction event, and the addon loaded after Auctionator
        -- (OptionalDeps), "Fish" comes after Auctionator's tabs, in the same row and look; without Auctionator,
        -- right after "Auctions"
        C_Timer.After(0, MakeSafe)
    end
end)

-- The setting or the price source changed (Auctionator's switch, or its failure: Catch/Prices.lua sends
-- PRICES_CHANGED); the scan's state changed. The panel redraws only while it shows.
local function Refresh()
    Apply()
    Update()
end
ns.On("SETTINGS_CHANGED", Refresh)
ns.On("PRICES_CHANGED", Refresh)
ns.On("AUCTION_STATE", Update)
