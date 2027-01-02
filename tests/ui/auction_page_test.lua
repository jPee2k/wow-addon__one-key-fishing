-- UI/Settings.lua: the "Auction prices" page (specs/019-auctionator-prices, User Story 3, FR-015 to FR-018): the
-- auction price switch moved here, the nested Auctionator switch, the source in use and the counts of the own
-- catches; the checkbox of the auction house's Fish tab (specs/038-auction-scan-button). The addon is loaded without
-- Auctionator; the stub is set afterwards (its presence is read at runtime).

local PRICED, UNPRICED = 6291, 6303
item_prices[UNPRICED] = 10

load_addon()

local L = ns.L
local Prices = ns.Prices
local MAIN, NESTED = L["Use auction prices for catch value"], L["Take prices from Auctionator"]
local NOT_INSTALLED = L["Auctionator is not installed."]
local UNSUPPORTED = L["This version of Auctionator is not supported."]
local FAILED = L["Auctionator failed this session: the addon's own scan is in use."]
local FROM_AUCTIONATOR = L["Prices come from Auctionator."]
local OFF = L["Auction prices are off: catch values use vendor prices."]
local page = settings_pages[L["Auction prices"]]
local SHOW_TAB = L["Show the Fish tab on the auction house"]
local ELSEWHERE = L["The scan stays in the statistics window, the minimap menu and /okf scan."]

ns.Stats.GetTotal().items[PRICED] = 2
ns.Stats.GetTotal().items[UNPRICED] = 5

local function reopen()
    page:Hide()
    page:Show()
end

local function checkbox_of(text)
    return assert(find_frame(text, page), "the label " .. text).parent
end

local function shows(text)
    local line = find_frame(text, page)
    return line ~= nil and line:IsShown()
end

local function counts_text()
    local c = Prices.CountSources()
    return (L["Your catches: %d priced by Auctionator, %d by the addon's scan, %d at vendor price, " ..
        "%d without a price."]):format(c.auctionator, c.own, c.vendor, c.none)
end

local function click(box, checked)
    box:SetChecked(checked)
    box.scripts.OnClick(box)
end

test("the page holds the auction price switch, which left the main page; it has no button", function()
    assert(page, "registered as a subcategory")
    reopen()
    eq(checkbox_of(MAIN):GetChecked(), true, "on by default")
    settings_pages["OneKeyFishing"]:Show()
    eq(find_frame(MAIN, settings_pages["OneKeyFishing"]), nil, "no longer on the main page")
    eq(find_frame(L["Scan auction prices"], page), nil, "no scan button")
    eq(find_frame(L["Scan fish prices"], page), nil, "nor the auction window's")
end)

test("without Auctionator: its switch is inactive with a note, the source is the addon's own scan", function()
    reopen()
    eq(checkbox_of(NESTED):IsEnabled(), false, "inactive")
    eq(shows(NOT_INSTALLED), true, "the note")
    eq(shows(L["Prices come from the addon's own scan (no scan yet)."]), true, "no scan yet")
    eq(shows(counts_text()), true, "the counts")
    ns.db.prices[PRICED] = { price = 300, quantity = 20, lots = 5, time = 1700000000 }
    reopen()
    eq(ns.FormatDateTime(1700000000), date("%Y-%m-%d %H:%M", 1700000000), "one date format (spec 031)")
    eq(shows((L["Prices come from the addon's own scan (last scan %s)."]):format(ns.FormatDateTime(1700000000))),
        true, "the last scan's time")
    eq(shows(counts_text()), true, "the counts follow")
    ns.db.prices[PRICED] = nil
end)

-- Spec 038: the auction house's Fish tab (User Story 2, FR-005 to FR-007).
test("the Fish tab's checkbox: on by default, written at once; the line only while it is off", function()
    reopen()
    local box = checkbox_of(SHOW_TAB)
    eq(box:GetChecked(), true, "on by default")
    eq(box:IsEnabled(), true, "usable without Auctionator")
    eq(shows(ELSEWHERE), false, "no line while on")
    local changed
    ns.On("SETTINGS_CHANGED", function(key) changed = key end)
    click(box, false)
    eq(ns.db.settings.auctionTab, false, "written")
    eq(changed, "auctionTab", "SETTINGS_CHANGED with its key")
    eq(shows(ELSEWHERE), true, "the line says where the scan is")
    ns.db.settings.minimapButton = false
    reopen()
    eq(shows(ELSEWHERE), true, "the same line without the minimap button (the Addon Compartment opens its menu)")
    ns.db.settings.minimapButton = true
    click(box, true)
    eq(ns.db.settings.auctionTab, true, "on again")
    eq(shows(ELSEWHERE), false, "the line goes")
end)

test("the first design's controls are gone: no Reset position, no scan button switch", function()
    reopen()
    eq(find_frame("Reset position", page), nil, "no Reset position")
    eq(find_frame("Show the scan button on the auction house", page), nil, "no scan button switch")
end)

-- Spec 031 FR-009: a loaded Auctionator of another shape is not "not installed".
test("an Auctionator without the functions the addon needs is named as not supported", function()
    Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function() end } } } -- no update notice
    reopen()
    eq(checkbox_of(NESTED):IsEnabled(), false, "inactive")
    eq(shows(UNSUPPORTED), true, "the note names the version")
    eq(shows(NOT_INSTALLED), false, "not the other note")
    Auctionator = {} -- no API at all
    reopen()
    eq(shows(UNSUPPORTED), true, "a table without its API")
    Auctionator = nil
    reopen()
    eq(shows(NOT_INSTALLED), true, "without Auctionator: not installed")
    eq(shows(UNSUPPORTED), false, "and not the other note")
end)

local stub = { prices = { [PRICED] = 500 } }
stub.API = { v1 = {
    GetAuctionPriceByItemID = function(_, itemID) return stub.prices[itemID] end,
    RegisterForDBUpdate = function() end,
} }

test("with Auctionator: both switches usable, the source and the four counts", function()
    Auctionator = stub
    reopen()
    eq(checkbox_of(NESTED):IsEnabled(), true, "usable")
    eq(checkbox_of(NESTED):GetChecked(), true, "on by default")
    eq(shows(NOT_INSTALLED), false, "no note")
    eq(shows(FROM_AUCTIONATOR), true, "the source")
    local c = Prices.CountSources()
    eq(c.auctionator .. " " .. c.own .. " " .. c.vendor .. " " .. c.none, "1 0 1 0", "the counts themselves")
    eq(shows(counts_text()), true, "the counts line")
end)

-- Spec 038 User Story 3 (FR-009): with Auctionator's prices the tab is hidden anyway; its checkbox rests and keeps its
-- value.
test("with Auctionator's prices the checkbox is inactive and keeps its value", function()
    ns.db.settings.auctionTab = false
    reopen()
    local box = checkbox_of(SHOW_TAB)
    eq(box:IsEnabled(), false, "the checkbox inactive")
    eq(box:GetChecked(), false, "showing its saved value")
    eq(box.label.fontObject, "GameFontDisable", "its label grey")
    eq(shows(ELSEWHERE), false, "no line: there is no scan with Auctionator's prices")
    Prices.SetAuctionator(false)
    eq(box:IsEnabled(), true, "active at once when Auctionator's prices are off")
    eq(box.label.fontObject, "GameFontHighlight", "its label bright")
    eq(shows(ELSEWHERE), true, "the line, the checkbox being off")
    eq(ns.db.settings.auctionTab, false, "its value kept")
    Prices.SetAuctionator(true)
    eq(box:IsEnabled(), false, "inactive again")
    ns.db.settings.auctionTab = true
    reopen()
    eq(box:GetChecked(), true, "on")
end)

test("the page redraws while shown when the prices change", function()
    stub.prices[UNPRICED] = 700
    ns.Fire("PRICES_CHANGED")
    eq(Prices.CountSources().auctionator, 2, "two priced now")
    eq(shows(counts_text()), true, "the counts line follows")
    stub.prices[UNPRICED] = nil
    ns.Fire("PRICES_CHANGED")
end)

test("the auction price switch off: the Auctionator switch is inactive, values are vendor prices", function()
    local changed
    ns.On("SETTINGS_CHANGED", function(key) changed = key end)
    click(checkbox_of(MAIN), false)
    eq(ns.db.settings.auctionPrices, false, "written")
    eq(changed, "auctionPrices", "through the setter: SETTINGS_CHANGED")
    eq(checkbox_of(NESTED):IsEnabled(), false, "inactive")
    eq(shows(NOT_INSTALLED), false, "no note: Auctionator is there")
    eq(shows(OFF), true, "the source line")
    click(checkbox_of(MAIN), true)
    eq(checkbox_of(NESTED):IsEnabled(), true, "usable again")
    eq(shows(FROM_AUCTIONATOR), true, "the source again")
end)

test("the Auctionator switch off: the addon's own scan is the source", function()
    local changed
    ns.On("SETTINGS_CHANGED", function(key) changed = key end)
    click(checkbox_of(NESTED), false)
    eq(ns.db.settings.auctionatorPrices, false, "written")
    eq(changed, "auctionatorPrices", "through the setter: SETTINGS_CHANGED")
    eq(shows(L["Prices come from the addon's own scan (no scan yet)."]), true, "the source line")
    eq(checkbox_of(NESTED):IsEnabled(), true, "still usable")
    click(checkbox_of(NESTED), true)
    eq(shows(FROM_AUCTIONATOR), true, "back")
end)

test("after a failing call the page says that Auctionator failed, not that it is not installed", function()
    stub.API.v1.GetAuctionPriceByItemID = function() error("broken") end
    Prices.Get(PRICED)
    eq(#take_errors(), 1, "the failure, handed on once")
    advance(0.1) -- its PRICES_CHANGED, which the shown page follows
    eq(checkbox_of(NESTED):IsEnabled(), false, "inactive")
    eq(shows(FAILED), true, "the failure note")
    eq(shows(NOT_INSTALLED), false, "not the other note")
    eq(shows(L["Prices come from the addon's own scan (no scan yet)."]), true, "the own scan is the source")
    local box = checkbox_of(SHOW_TAB)
    eq(box:IsEnabled(), true, "the Fish tab's checkbox active at once (spec 038 FR-009)")
    eq(box.label.fontObject, "GameFontHighlight", "its label bright")
end)

-- Spec 031 FR-006 and FR-007: while shown, the page follows the statistics and the item data of the catches.
local NEW, LATE, OTHER_ITEM = 6289, 6308, 99999
ns.Mode.IsActive = function() return true end
ns.Fire("MODE_CHANGED", true)

test("while shown the counts follow a new catch within a second, without being shown again", function()
    reopen()
    fish_cast({ { NEW, 1 } })
    tick(page, 1.1)
    eq(shows(counts_text()), true, "the new catch is counted")
end)

test("a catch whose item data arrives later is counted by its source once it arrives", function()
    item_info_missing[LATE] = true
    ns.Stats.GetTotal().items[LATE] = 1
    reopen()
    eq(shows(counts_text()), true, "counted without a price while its data is missing")
    item_info_missing[LATE] = nil
    item_prices[LATE] = 10
    local calls, count = 0, Prices.CountSources
    Prices.CountSources = function()
        calls = calls + 1
        return count()
    end
    -- Review of spec 031: the data of many caught items arrives in a burst after a login; the page counts once for
    -- the burst, on its next second, and never while it is not shown (OnUpdate runs only then).
    fire("GET_ITEM_INFO_RECEIVED", LATE, true)
    fire("GET_ITEM_INFO_RECEIVED", PRICED, true)
    fire("GET_ITEM_INFO_RECEIVED", UNPRICED, true)
    fire("GET_ITEM_INFO_RECEIVED", OTHER_ITEM, true)
    eq(calls, 0, "no count for each item")
    tick(page, 1.1)
    eq(calls, 1, "one count for the burst")
    Prices.CountSources = count
    eq(shows(counts_text()), true, "the counts follow its data")
    calls = 0
    Prices.CountSources = function()
        calls = calls + 1
        return count()
    end
    fire("GET_ITEM_INFO_RECEIVED", OTHER_ITEM, true)
    tick(page, 1.1)
    Prices.CountSources = count
    eq(calls, 0, "another item's data does not redraw the page")
end)

test("while shown the counts follow a reset of the statistics", function()
    ns.Stats.ResetAll()
    tick(page, 1.1)
    eq(shows(counts_text()), true, "the counts after the reset")
    eq(Prices.CountSources().vendor, 0, "nothing left to count")
end)

-- Review of spec 031: a page left selected when the settings panel closes keeps its own shown flag; it counts nothing
-- until the panel shows it again.
test("a page whose settings panel is closed counts nothing on new prices or item data", function()
    local panel = CreateFrame("Frame")
    panel:Hide()
    page.parent = panel
    local calls, count = 0, Prices.CountSources
    Prices.CountSources = function()
        calls = calls + 1
        return count()
    end
    ns.Fire("PRICES_CHANGED")
    fire("GET_ITEM_INFO_RECEIVED", PRICED, true)
    tick(page, 1.1)
    Prices.CountSources = count
    page.parent = nil
    eq(calls, 0, "no count while the panel is closed")
end)

-- Spec 038 FR-006: an update from a version without the Fish tab, or with the first design's (never released) keys,
-- starts with the checkbox on; the first design's keys are left unread.
test("after an update the Fish tab's checkbox is on", function()
    local db = OneKeyFishingDB
    db.settings.auctionTab = nil
    db.settings.auctionButton = false
    db.auctionButtonPos = { -300, 10 }
    login_with(db, OneKeyFishingCharDB, true, false)
    eq(ns.db.settings.auctionTab, true, "on")
    local updated = settings_pages[ns.L["Auction prices"]]
    updated:Hide()
    updated:Show()
    eq(assert(find_frame(SHOW_TAB, updated), "the checkbox").parent:GetChecked(), true, "the checkbox shows it")
end)
