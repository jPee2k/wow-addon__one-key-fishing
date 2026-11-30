-- The statistics table lays out only its shown rows (specs/031-tech-debt-batch FR-001 to FR-003): without a camp bonus
-- cast and a Luremaster proc, the four rows they show stay hidden and leave no gap, and "Top catches" takes the room
-- (8 lines instead of 5). The "Cut short" row (spec 032) is always shown. Its own session:
-- tests/ui/stats_window_test.lua runs one fishing session in ordered steps.

load_addon()

ns.Mode.IsActive = function() return true end
ns.Fire("MODE_CHANGED", true)
-- Eight different fish, one each: enough to fill 8 lines.
local ITEMS = { 6303, 6291, 6289, 6308, 6358, 6359, 6361, 6362 }
for _, itemID in ipairs(ITEMS) do
    fish_cast({ { itemID, 1 } })
end

ns.StatsFrame.Toggle()
local window = _G.OneKeyFishingStatsFrame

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

test("the freed room goes to Top catches: 8 lines, all shown with 8 items; Zones follows them", function()
    eq(y(window.itemsHeader), -378, "72 px higher than with every row shown (-450)")
    eq(#window.itemLines, 8, "8 line frames")
    eq(window.topCount, 8, "8 lines in use")
    eq(ShownLines(), 8, "the 8 caught items")
    eq(y(window.itemLines[8]), -378 - 8 * 18 - 2, "the 8th line")
    eq(y(window.zonesHeader), -378 - 9 * 18 - 12, "Zones after the 8 lines (-552)")
    eq(window:GetHeight(), 736, "the window keeps its height")
end)
