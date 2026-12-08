-- The statistics window's bottom row (specs/031-tech-debt-batch FR-004): a "Scan auction prices" button too wide for
-- the row (as a long translation makes it) wraps to a row of its own; while the prices come from Auctionator the
-- button is hidden and its row goes too, so no empty strip stays under the buttons.

load_addon()

-- The stubs give a button no text width (its minimum width); the scan button's text reads 600 px wide here.
string_widths[ns.L["Scan auction prices"]] = 600
ns.StatsFrame.Toggle()
local window = _G.OneKeyFishingStatsFrame
local resetSession = assert(find_frame(ns.L["Reset session"], window), "the Reset session button")
local scan = assert(find_frame(ns.L["Scan auction prices"], window), "the scan button")

local function Bottom(frame)
    local point = anchor(frame, "BOTTOMLEFT")
    return point and point[3]
end

local auctionator = auctionator_api()

test("a wrapping scan button has a row of its own: the window grows by it", function()
    assert(scan:IsShown(), "shown")
    eq(window:GetHeight(), 736 + 28, "the height with the wrap row")
    eq(Bottom(resetSession), 40, "the left buttons a row up")
    eq(Bottom(scan), 12, "Scan at the bottom left")
end)

-- Spec 036: Zones keep a place from the window's top and the list fills the room above them; the wrap row grows the
-- window at the bottom only, so neither moves.
test("the wrap row moves neither the Best catches list nor Zones", function()
    eq(window.scanWraps, true, "wrapped")
    eq(anchor(window.itemsHeader, "TOPLEFT")[3], -378, "the list's header (no optional row shown)")
    eq(window.listCount, 9, "its 9 lines")
    eq(anchor(window.zonesHeader, "TOPLEFT")[3], -570, "Zones at their place")
end)

test("with Auctionator's prices the scan button and its row go", function()
    Auctionator = auctionator
    ns.StatsFrame.Refresh()
    assert(not scan:IsShown(), "hidden")
    eq(window:GetHeight(), 736, "no empty strip")
    eq(Bottom(resetSession), 12, "the left buttons at the bottom")
end)

test("without them the row comes back", function()
    Auctionator = nil
    ns.StatsFrame.Refresh()
    assert(scan:IsShown(), "shown again")
    eq(window:GetHeight(), 736 + 28, "the wrap row again")
    eq(Bottom(resetSession), 40, "the left buttons a row up")
end)

-- Review of spec 031: a height change must not move the title and the table, so the window hangs by its top edge; since
-- spec 036 by its top-left corner (a fold keeps it too), where the default place put it.
test("the window hangs by its top-left corner, so the wrap row grows and shrinks it at the bottom only", function()
    eq(anchor(window, "CENTER"), nil, "not anchored by its center, which would move the top by half the change")
    local point = assert(anchor(window, "TOPLEFT"), "anchored by its top-left corner")
    eq(point[2], UIParent, "to the screen")
    eq(point[3], "BOTTOMLEFT", "measured from the screen's bottom left")
    eq(point[5], 1080 / 2 + 736 / 2, "a window of 736 px sits where it did: its top 368 px above the screen's centre")
    eq(point[4], (1920 - window:GetWidth()) / 2, "centered")
end)

-- Review of spec 031: the scan button and the bottom row follow Auctionator also when the window opens on another tab.
test("opened on the catalog with Auctionator's prices, the window has no wrap row either", function()
    window:Hide()
    Auctionator = auctionator
    ns.Fire("PRICES_CHANGED")
    ns.StatsFrame.OpenCatalog()
    assert(window.catalogPage:IsShown(), "on the catalog")
    eq(window:GetHeight(), 736, "no empty strip at the bottom")
    Auctionator = nil
    ns.Fire("PRICES_CHANGED")
    eq(window:GetHeight(), 736 + 28, "the wrap row back while the window is open")
end)

-- Review of spec 031: the game anchors a dragged frame by a point of its own; the window hangs by its top again, so
-- the wrap row still moves only its bottom edge after a drag.
test("after a drag the window hangs by its top-left corner where it was dropped", function()
    window.GetLeft = function() return 100 end
    window.GetTop = function() return 600 end
    window.scripts.OnDragStop(window)
    window.GetLeft, window.GetTop = nil, nil
    local point = assert(anchor(window, "TOPLEFT"), "anchored by its top-left corner")
    eq(point[2], UIParent, "to the screen")
    eq(point[3], "BOTTOMLEFT", "measured from the screen's bottom left")
    eq(point[4], 100, "where it was dropped: left")
    eq(point[5], 600, "and top")
    eq(anchor(window, "TOP"), nil, "the first anchor is gone")
end)
