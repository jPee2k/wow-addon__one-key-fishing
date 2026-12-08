-- The statistics tab and the receipt (spec 035): the money rows and the Best catches lines (spec 036: the price per
-- piece, the sum in the line's tooltip) show what the catches were worth when they were made; the Value row's tooltip
-- says so, and how many pieces still wait for a fresh price.

local FISH, FEW = 6303, 6291
local wall = 1800000000
time = function() return wall end

item_prices[FISH], item_prices[FEW] = 5, 5
load_addon()
-- These tests read the full window: fishing mode does not open the compact one here (specs/036-stats-window).
ns.db.settings.compactWithMode = false
advance(3)

local VALUE, GOLD_PER_HOUR = "value", "goldPerHour" -- row keys of UI/StatsFrame.lua ROWS

-- Fishing mode on; two Fish caught with a fresh reliable auction price of 50c: a closed catch.
ns.db.prices[FISH] = { price = 50, quantity = 10, lots = 5, time = wall - 60 }
ns.Mode.IsActive = function() return true end
ns.Fire("MODE_CHANGED", true)
fish_cast({ { FISH, 2 } })
advance(3600) -- an hour of fishing time, so the rates are shown

ns.StatsFrame.Toggle()
local window = _G.OneKeyFishingStatsFrame

local function cell(row, column)
    return window.cells[row][column or 1].text
end

-- The lines of the Value row's tooltip (the first is the row's label).
local function value_tooltip()
    for _, entry in ipairs(window.tableEntries) do
        if entry.definition.key == VALUE then
            entry.hover:GetScript("OnEnter")(entry.hover)
            return tooltip_lines
        end
    end
    error("no Value row")
end

local function item_line(itemID)
    for _, line in ipairs(window.itemLines) do
        if line.itemID == itemID then
            return line
        end
    end
    error("no Best catches line for item " .. itemID)
end

test("the Value cells show the recorded value in the three columns", function()
    for column = 1, 3 do
        eq(cell(VALUE, column), "100c", "column " .. column)
    end
    assert(cell(GOLD_PER_HOUR) ~= "-", "Gold per hour is shown")
end)

test("a price change and Refresh move neither Value nor Gold per hour", function()
    local perHour = cell(GOLD_PER_HOUR)
    ns.db.prices[FISH] = { price = 5000, quantity = 10, lots = 5, time = wall }
    ns.Fire("PRICES_CHANGED")
    tick(window)
    click(ns.L["Refresh"], window)
    for column = 1, 3 do
        eq(cell(VALUE, column), "100c", "column " .. column)
    end
    eq(cell(GOLD_PER_HOUR), perHour, "Gold per hour is the recorded value over the fishing time")
end)

test("a Best catches line shows the price per piece when caught; its tooltip the recorded sum", function()
    local line = item_line(FISH)
    eq(line.value.text, "50c", "a piece at the price of its catch, not at today's 5000c")
    line.scripts.OnEnter(line)
    local found = false
    for _, text in ipairs(tooltip_lines) do
        found = found or text == (ns.L["Value when caught: %s"]):format("100c")
    end
    assert(found, "the two pieces' recorded sum in the tooltip")
end)

test("the Value row's tooltip: the price rule, a catch keeps its price; no waiting line with none open", function()
    local rule = "Items caught, at the higher of vendor and auction price; with few lots listed, the vendor price."
    local lines = value_tooltip()
    eq(lines[1], ns.L["Value"], "the label")
    eq(lines[2], ns.L[rule], "the price rule")
    eq(lines[3], ns.L["Each catch keeps the price of the moment it was caught."], "the receipt")
    eq(#lines, 3, "nothing waits: no further line")
end)

test("a catch that waits for a fresh price adds the waiting line; the sums carry no mark", function()
    ns.db.prices[FEW] = { price = 400, quantity = 2, lots = 1, time = wall } -- a price on few lots: not used
    fish_cast({ { FEW, 1 } })
    tick(window)
    eq(ns.Stats.OpenPieces(), 1, "one piece is open")
    local lines = value_tooltip()
    eq(#lines, 4, "one more line")
    eq(lines[4], (ns.L["Waiting for a fresh auction price (up to 7 days): %d"]):format(1), "the waiting line")
    eq(cell(VALUE, 3), "105c", "the all-time value: the vendor price for the item on few lots, no mark")
    local text = item_line(FEW).value.text
    eq(text, "5c", "its Best catches line: the recorded price of its one piece")
    assert(not text:find(ns.L["few lots"], 1, true), "no 'few lots' mark on a recorded value")
end)
