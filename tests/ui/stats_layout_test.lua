-- The statistics table lays out only its shown rows (specs/031-tech-debt-batch FR-001 to FR-003): without a camp bonus
-- cast and a Luremaster proc, the four rows they show stay hidden and leave no gap. The Best catches list takes every
-- line between the table and Zones, which keep a fixed place (specs/036-stats-window FR-011, SC-002, research R6): 5
-- lines with every row shown, one more per hidden row, 9 with all four hidden. The "Cut short" row (spec 032) is
-- always shown. Its own session: tests/ui/stats_window_test.lua runs one fishing session in ordered steps.

load_addon()
ns.db.settings.compactWithMode = false -- the full window only (fishing mode would open the compact view)

ns.Mode.IsActive = function() return true end
ns.Fire("MODE_CHANGED", true)
-- Ten different fish, one each: more than the 9 lines.
local ITEMS = { 6303, 6291, 6289, 6308, 6358, 6359, 6361, 6362, 6299, 6317 }
for _, itemID in ipairs(ITEMS) do
    fish_cast({ { itemID, 1 } })
end

ns.StatsFrame.Toggle()
local window = _G.OneKeyFishingStatsFrame
local ZONES_Y = -570 -- Zones' header with every optional row shown, as in 1.8.4

local function y(frame)
    return anchor(frame, "TOPLEFT")[3]
end

local function ShownLines()
    local shown = 0
    for _, line in ipairs(window.itemLines) do
        if line:IsShown() then
            shown = shown + 1
        end
    end
    return shown
end

-- The lowest shown line's top stays a line and the gap above Zones' header (FR-011: nothing overlaps).
local function CheckRoom(what)
    for i, line in ipairs(window.itemLines) do
        if line:IsShown() then
            assert(y(line) - 18 >= y(window.zonesHeader) + 10, what .. ": line " .. i .. " clear of Zones")
        end
    end
end

test("without a camp bonus cast and a proc the rows follow each other with no gap", function()
    local parts = window.rowParts
    assert(not parts.bonusCasts.label:IsShown() and not parts.talentPieces.label:IsShown(), "the four rows hidden")
    assert(parts.cut.label:IsShown(), "the Cut short row is shown")
    local results = { "casts", "catches", "misses", "cut", "catchesPerHour" }
    for i = 2, #results do
        eq(y(parts[results[i]].label), y(parts[results[i - 1]].label) - 18, results[i])
    end
    -- The "Money" section header (24 px) comes right after Catches per hour: no room is kept for the hidden rows.
    eq(y(parts.value.label), y(parts.catchesPerHour.label) - 24 - 18, "Value after the Money header")
    eq(y(parts.goldPerHour.label), y(parts.value.label) - 18, "Gold per hour")
    eq(y(parts.goldPerHour.hover), y(parts.goldPerHour.label), "the row's hover moves with it")
    eq(y(window.cells.goldPerHour[3]), y(parts.goldPerHour.label), "its cells too")
end)

test("all four rows hidden: the list has 9 lines, Zones keep their place, nothing overlaps", function()
    eq(y(window.itemsHeader), -378, "72 px higher than with every row shown (-450)")
    eq(#window.itemLines, 9, "9 line frames")
    eq(window.listCount, 9, "9 lines in use")
    eq(ShownLines(), 9, "9 of the 10 caught items")
    eq(y(window.itemLines[9]), -378 - 9 * 18 - 2, "the 9th line")
    eq(y(window.zonesHeader), ZONES_Y, "Zones where they are with every row shown")
    CheckRoom("four hidden")
    eq(window:GetHeight(), 736, "the window keeps its height")
end)

test("ListLines: every line between the list's header and Zones, at least 5", function()
    local ListLines = ns.StatsFrame.ListLines
    eq(ListLines(-450, ZONES_Y), 5, "every optional row shown")
    eq(ListLines(-414, ZONES_Y), 7, "two hidden")
    eq(ListLines(-378, ZONES_Y), 9, "four hidden")
    eq(ListLines(-540, ZONES_Y), 5, "never fewer than 5")
end)

-- A row added to the table without a look at the list's room fails here: the lines created are those the room
-- with every optional row hidden gives.
test("9 lines are what the table leaves with every optional row hidden", function()
    local optional = 0
    for _, entry in ipairs(window.tableEntries) do
        if entry.definition.bonusOnly or entry.definition.talentOnly then
            optional = optional + 1
        end
    end
    eq(optional, 4, "the four optional rows")
    local allShownTop = y(window.itemsHeader) - optional * 18
    eq(allShownTop, -450, "the list's header with every row shown")
    eq(ns.StatsFrame.ListLines(y(window.itemsHeader), ZONES_Y), #window.itemLines, "the lines created")
end)

test("the two camp rows shown: 7 lines; all four: 5; Zones never move", function()
    ns.Stats.GetTotal().bonusCasts = 1
    ns.StatsFrame.Refresh()
    eq(window.listCount, 7, "7 lines")
    eq(ShownLines(), 7, "7 items shown")
    eq(y(window.zonesHeader), ZONES_Y, "Zones in place")
    CheckRoom("two hidden")
    ns.Stats.GetTotal().talentProcs = 1
    ns.StatsFrame.Refresh()
    eq(y(window.itemsHeader), -450, "the list's header of 1.8.4")
    eq(window.listCount, 5, "5 lines")
    eq(ShownLines(), 5, "5 items shown")
    eq(y(window.zonesHeader), ZONES_Y, "Zones in place")
    CheckRoom("all shown")
    ns.Stats.GetTotal().bonusCasts, ns.Stats.GetTotal().talentProcs = 0, 0
    ns.StatsFrame.Refresh()
    eq(window.listCount, 9, "back to 9")
end)

test("fewer items than lines: the rest stay empty, Zones in place", function()
    ns.BestCatches.SetBucket("session")
    ns.Stats.ResetSession()
    fish_cast({ { 6303, 1 } })
    fish_cast({ { 6291, 1 } })
    ns.StatsFrame.Refresh()
    eq(ShownLines(), 2, "two lines")
    eq(window.listCount, 9, "the room is the same")
    eq(y(window.zonesHeader), ZONES_Y, "Zones in place")
    ns.BestCatches.SetBucket("total")
    ns.StatsFrame.Refresh()
end)

