-- The statistics window: what is redrawn when, and how values are shown.
-- The tests are the steps of one fishing session and run in order: each one starts where the previous ended.

local FISH = 6303
item_prices[FISH] = 5 -- vendor price

load_addon()
-- These tests read the full window: fishing mode does not open the compact one here (specs/036-stats-window).
ns.db.settings.compactWithMode = false

-- Row keys of UI/StatsFrame.lua ROWS; columns: 1 session, 2 this zone, 3 all time.
local TIME_FISHING, CASTS, CATCHES, MISSES = "timeFishing", "casts", "catches", "misses"
local CATCHES_PER_HOUR, VALUE, GOLD_PER_HOUR = "catchesPerHour", "value", "goldPerHour"
local CUT = "cut" -- spec 032

-- Fishing mode on, one cast that brings two fish worth 50c each at the auction house. The price is there before the
-- catch: a catch records its value at the moment it is made (spec 035). It is an old price, so the catch stays open.
ns.db.prices[FISH] = { price = 50, time = os.time({ year = 2026, month = 10, day = 23, hour = 14, min = 5 }) }
ns.Mode.IsActive = function() return true end
ns.Fire("MODE_CHANGED", true)
ns.Fire("FISHING_CAST_START", 7620)
loot = { fishing = true, items = { { FISH, 2 } } }
fire("LOOT_READY")
loot = nil

ns.StatsFrame.Toggle()
local window = _G.OneKeyFishingStatsFrame

local function cell(row, column)
    return window.cells[row][column or 1].text
end

test("opening the window fills the table", function()
    assert(window:IsShown(), "window shown")
    eq(cell(CASTS), "1", "casts")
    eq(cell(CATCHES), "1", "catches")
    eq(cell(VALUE), "100c", "value: the auction price beats the vendor price")
    eq(cell(TIME_FISHING), "0:00:00", "session time")
    eq(cell(TIME_FISHING, 2), "0m", "zone time")
    eq(cell(TIME_FISHING, 3), "0m", "all-time time")
end)

test("one catch in the zone list reads '1 catch' (spec 010 US5)", function()
    eq(window.zoneLines[1].detail.text, (ns.L["1 catch, %s"]):format("0m"), "singular")
end)

test("the prices line shows the scan date", function()
    assert(window.prices.text:find("2026-10-23 14:05", 1, true), window.prices.text)
end)

test("while fishing only the time rows tick", function()
    local rate = cell(CATCHES_PER_HOUR)
    advance(3725)
    tick(window)
    eq(cell(TIME_FISHING), "1:02:05", "session time with seconds")
    eq(cell(TIME_FISHING, 2), "1h 02m", "zone time in hours and minutes")
    eq(cell(TIME_FISHING, 3), "1h 02m", "all-time time")
    eq(cell(CATCHES_PER_HOUR), rate, "rate unchanged")
end)

test("a new cast shows up on the next tick, with the rates", function()
    ns.Fire("FISHING_CAST_STOP")
    ns.Fire("FISHING_CAST_START", 7620)
    eq(cell(CASTS), "1", "not before the tick")
    tick(window)
    eq(cell(CASTS), "2", "casts")
    eq(cell(CATCHES_PER_HOUR), "1.0", "1 catch in 1:02:05")
end)

test("a cast without loot counts as a miss a moment after it ends", function()
    ns.Fire("FISHING_CAST_STOP")
    advance(2) -- Catch.lua waits for late loot first
    tick(window)
    eq(cell(MISSES), "1", "nothing caught")
    eq(cell(CUT), "0", "no cast cut short (spec 032)")
end)

test("a cast cut short shows in its own row, not as Nothing caught (spec 032)", function()
    cut_cast()
    tick(window)
    eq(cell(CUT), "1", "cut short")
    eq(cell(MISSES), "1", "nothing caught unchanged")
    local total = ns.Stats.GetTotal()
    total.cut = nil -- a bucket saved before 032
    ns.StatsFrame.Refresh()
    eq(cell(CUT, 3), "0", "an old bucket reads 0")
    total.cut = 1
    ns.StatsFrame.Refresh()
end)

test("Refresh recomputes the rates with the current time", function()
    advance(3600)
    tick(window)
    eq(cell(CATCHES_PER_HOUR), "1.0", "unchanged by the tick")
    click(ns.L["Refresh"], window)
    eq(cell(CATCHES_PER_HOUR), "0.5", "1 catch in 2:02:05")
    eq(cell(GOLD_PER_HOUR), "49c", "100c in 2:02:05")
end)

test("the rate uses the game client's decimal separator, whatever the interface language", function()
    DECIMAL_SEPERATOR = ","
    click(ns.L["Refresh"], window)
    eq(ns.language, "enUS", "English interface")
    eq(cell(CATCHES_PER_HOUR), "0,5", "the client's separator")
    DECIMAL_SEPERATOR = "."
    click(ns.L["Refresh"], window)
    eq(cell(CATCHES_PER_HOUR), "0.5", "back to the point")
end)

test("Reset session redraws at once", function()
    click(ns.L["Reset session"], window)
    accept_popup()
    eq(cell(CASTS), "0", "session casts")
    eq(cell(CASTS, 3), "3", "all-time casts kept (a catch, a miss, a cast cut short)")
end)

test("short time format", function()
    local format = ns.Stats.FormatShortTime
    eq(format(59), "0m")
    eq(format(3725), "1h 02m")
    eq(format(1123300), "312h 01m")
end)

---------------------------------------------------------------------------
-- The bottom buttons (spec 007, User Story 5): a Scan button that does not fit wraps to the left of a new row.
---------------------------------------------------------------------------

test("button rows: everything fits in one row", function()
    local width, wraps = ns.StatsFrame.ButtonRows(394, 160, 580)
    eq(width, 580, "window width")
    eq(wraps, false, "one row")
end)

test("button rows: the window widens for the left buttons, Scan wraps", function()
    local width, wraps = ns.StatsFrame.ButtonRows(700, 200, 580)
    eq(width, 700, "window width")
    eq(wraps, true, "two rows")
end)

test("button rows: the left buttons fit, Scan does not", function()
    local width, wraps = ns.StatsFrame.ButtonRows(560, 160, 580)
    eq(width, 580, "window width")
    eq(wraps, true, "two rows")
end)

-- Auctionator as the price source (specs/019-auctionator-prices, User Stories 1 and 4). The stub is set after
-- load_addon(): its presence is read at runtime. That its update notice becomes PRICES_CHANGED is proven in
-- tests/catch/prices_update_test.lua; here the window follows PRICES_CHANGED.
local OTHER = 6291
local auctionator = { prices = {} }
auctionator.API = { v1 = {
    GetAuctionPriceByItemID = function(_, itemID) return auctionator.prices[itemID] end,
    RegisterForDBUpdate = function() end,
} }
local FROM_AUCTIONATOR = ns.L["Values: higher of vendor and Auctionator price."]

local function redraw()
    ns.Fire("PRICES_CHANGED")
    tick(window)
end

-- Spec 035: the catches above were made with an old own price, so they are open and take the first fresh price
-- once (the stub has no age function: its price counts as fresh); a later price moves nothing.
test("with Auctionator the open catches take its price once, shown without a reload; a later change moves nothing",
    function()
        local owned = ns.Stats.GetTotal().items[FISH]
        eq(cell(VALUE, 3), ns.FormatMoney(owned * 50), "recorded at the own price of the catch")
        Auctionator = auctionator
        auctionator.prices[FISH] = 80
        redraw()
        eq(cell(VALUE, 3), ns.FormatMoney(owned * 80), "the all-time value at Auctionator's price")
        eq(ns.Stats.OpenPieces(), 0, "the catches are closed")
        auctionator.prices[FISH] = 200
        redraw()
        eq(cell(VALUE, 3), ns.FormatMoney(owned * 80), "a closed catch keeps its value")
        eq(ns.db.prices[FISH].price, 50, "the addon's own price is untouched")
    end)

test("the values line names Auctionator; catches without its price are counted with the advice", function()
    eq(window.prices.text, FROM_AUCTIONATOR, "every own catch has its price: no count")
    ns.Stats.GetTotal().items[OTHER] = 1
    chat = {}
    redraw()
    eq(window.prices.text, FROM_AUCTIONATOR .. " " ..
        (ns.L["%d of your catches have no Auctionator price: run its scan."]):format(1), "one catch without it")
    eq(window.prices.text:find("price. 1 of", 1, true) ~= nil, true, "two sentences, the first with its full stop")
    eq(window.nextRank:GetMaxLines(), 2, "the values line may take two lines: the next-rank line keeps two")
    eq(#chat, 0, "nothing in chat")
    auctionator.prices[OTHER] = 30
    redraw()
    eq(window.prices.text, FROM_AUCTIONATOR, "the advice goes once Auctionator priced it")
    item_quality[OTHER] = 0
    auctionator.prices[OTHER] = nil
    redraw()
    eq(window.prices.text, FROM_AUCTIONATOR, "grey junk without its price gives no advice")
    item_quality[OTHER] = nil
    eq(window.nextRank:GetMaxLines(), 3, "one values line: the next-rank line has its three again")
    ns.Stats.GetTotal().items[OTHER] = nil
end)

test("with the Auctionator switch off the line is the addon's own again", function()
    ns.Prices.SetAuctionator(false)
    tick(window)
    eq(window.prices.text, (ns.L["Values: higher of vendor and auction price (scanned %s)"]):format(
        ns.FormatDateTime(ns.Prices.GetLastScanTime())), "the scan's line, the date as the settings page writes it")
    ns.Prices.SetAuctionator(true)
end)

test("the values line wraps inside the window, as wide as the next-rank line (spec 019 review)", function()
    local width = window.prices:GetWidth()
    assert(width and width > 0, "a width, so the line wraps instead of running past the window's edge")
    eq(width, window.nextRank:GetWidth(), "as wide as the next-rank line, clear of the Pin button")
end)

-- The camp bonus rows (specs/020-camp-buffs FR-035, research R12): the last two rows of "Results", shown in the three
-- columns once the total has a bonus cast, their place kept while hidden; the window two lines taller.
test("the camp bonus rows: hidden without a bonus cast, shown in three columns with one", function()
    local L = ns.L
    eq(window.cells.bonusCasts ~= nil, true, "the row exists")
    local parts = window.rowParts
    assert(not parts.bonusCasts.label:IsShown(), "hidden without a bonus cast")
    assert(not window.cells.bonusCatches[3]:IsShown(), "its cells too")
    eq(parts.bonusCasts.label.text, L["Casts with a camp bonus"], "the label")
    eq(parts.bonusCatches.label.text, L["Bonus catches"], "the label")
    auras[1280341] = { expirationTime = GetTime() + 3000, duration = 3600 }
    fire("UNIT_AURA", "player")
    fish_cast({ { FISH, 1 } })
    ns.StatsFrame.Refresh()
    assert(parts.bonusCasts.label:IsShown(), "shown")
    assert(parts.bonusCatches.label:IsShown(), "bonus catches shown")
    eq(cell("bonusCasts", 1), "1", "session")
    eq(cell("bonusCasts", 2), "1", "this zone")
    eq(cell("bonusCasts", 3), "1", "all time")
    eq(cell("bonusCatches", 3), "0", "0 bonus catches")
    auras[1280341] = nil
    fire("UNIT_AURA", "player")
end)

local function y(frame)
    return anchor(frame, "TOPLEFT")[3]
end

-- Spec 031: the table lays out only the shown rows; the Best catches list takes the room the hidden ones free (5 to 9
-- lines since spec 036: every line above Zones, which keep their place).
test("the camp bonus rows end the Results block; with only them shown Best catches has 7 lines", function()
    eq(window:GetHeight(), 736, "the height")
    local parts = window.rowParts
    eq(y(parts.bonusCasts.label), y(parts.catchesPerHour.label) - 18, "after Catches per hour")
    eq(y(parts.bonusCatches.label), y(parts.bonusCasts.label) - 18, "then Bonus catches")
    eq(parts.talentProcs, nil, "no procs row")
    eq(y(parts.value.label), y(parts.bonusCatches.label) - 24 - 18, "no room kept for the hidden Luremaster row")
    eq(y(window.itemsHeader), -450 + 36, "two lines higher than with every row shown")
    eq(window.listCount, 7, "7 lines")
    eq(y(window.zonesHeader), -570, "Zones where it is with every row shown")
end)

test("the Luremaster rows show once the total has a proc", function()
    local parts = window.rowParts
    assert(not parts.talentPieces.label:IsShown(), "hidden without a proc")
    ns.IsFishingPoleEquipped = function() return true end
    traits = { configs = { [1187] = 4711 }, nodes = { [110293] = { activeRank = 1 } } }
    fire("TRAIT_CONFIG_LIST_UPDATED")
    temp_enchant = { enchantID = 265 }
    fish_cast({ { 13758, 1 }, { 8365, 1 } }, nil, nil, { 1, 1 })
    temp_enchant = nil
    window.scripts.OnUpdate(window, 2)
    assert(parts.talentPieces.label:IsShown(), "shown")
    eq(parts.talentPieces.label.text, ns.L["Luremaster extra fish"], "the label")
    eq(window.cells.talentPieces[3].text, "1", "one extra fish")
end)

test("with every row shown the places are those of 1.8.4: Best catches lists 5", function()
    local parts = window.rowParts
    eq(y(parts.talentPieces.label), y(parts.bonusCatches.label) - 18, "the Luremaster extra fish after Bonus catches")
    eq(y(parts.talentValue.label), y(parts.goldPerHour.label) - 18, "the value after Gold per hour")
    eq(y(window.itemsHeader), -378 - 36 - 36, "Best catches four lines lower than with the four rows hidden (-378)")
    eq(window.listCount, 5, "5 lines")
    for i = 6, 9 do
        assert(not window.itemLines[i]:IsShown(), "line " .. i .. " hidden")
    end
    eq(y(window.zonesHeader), -570, "Zones in its place")
end)

test("a reset hides the four rows again and lays the table out without them", function()
    ns.Stats.ResetAll()
    ns.StatsFrame.Refresh()
    local parts = window.rowParts
    assert(not parts.bonusCasts.label:IsShown() and not parts.talentValue.label:IsShown(), "hidden")
    eq(y(parts.value.label), y(parts.catchesPerHour.label) - 24 - 18, "no gap")
    eq(y(window.itemsHeader), -378, "Best catches up again")
    eq(window.listCount, 9, "9 lines")
    eq(y(window.zonesHeader), -570, "Zones in their place")
end)
