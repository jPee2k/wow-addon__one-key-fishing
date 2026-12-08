-- The statistics window's saved state (specs/036-stats-window FR-018 to FR-020a, SC-005, research R12, R13, R15): the
-- fold and the dragged place survive a /reload, a login and another character; Toggle opens in the saved state; a
-- named tab unfolds, also a closed window saved folded; the window's name leaves the Escape list while folded; a place
-- off the screen comes back onto it. The tests run in order; some log in again with the saved tables.

load_addon()
ns.db.settings.compactWithMode = false

local NAME = "OneKeyFishingStatsFrame"

local function window()
    return _G[NAME]
end

local function fold()
    window().fold.scripts.OnClick(window().fold, "LeftButton")
end

-- Drops the window at a place, as a drag that ends there.
local function drag(left, top)
    local w = window()
    w:ClearAllPoints()
    w:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    w.scripts.OnDragStop(w)
end

local function escapeEntries()
    local count = 0
    for _, name in ipairs(UISpecialFrames) do
        count = count + (name == NAME and 1 or 0)
    end
    return count
end

-- Counts calls of a module function while fn runs.
local function counting(module, name, fn)
    local calls, original = 0, module[name]
    module[name] = function(...)
        calls = calls + 1
        return original(...)
    end
    fn()
    module[name] = original
    return calls
end

test("the fold and the dragged place survive a /reload, a login and another character", function()
    ns.StatsFrame.Toggle()
    fold()
    drag(300, 700)
    eq(ns.db.statsFolded, true, "the fold saved")
    eq(table.concat(ns.db.statsPos, " "), "TOPLEFT BOTTOMLEFT 300 700", "the place saved")
    for _, login in ipairs({ { false, true, "a /reload" }, { true, false, "a login" } }) do
        login_with(OneKeyFishingDB, OneKeyFishingCharDB, login[1], login[2])
        ns.StatsFrame.Toggle()
        eq(ns.StatsFrame.IsFolded(), true, login[3] .. ": folded")
        eq(window():GetLeft(), 300, login[3] .. ": left")
        eq(window():GetTop(), 700, login[3] .. ": top")
    end
    login_with(OneKeyFishingDB, nil, true, false)
    ns.db.settings.compactWithMode = false
    ns.StatsFrame.Toggle()
    eq(ns.StatsFrame.IsFolded(), true, "another character: folded")
    eq(window():GetTop(), 700, "another character: the place")
end)

test("Toggle hides a shown window and shows a hidden one in the saved state", function()
    ns.StatsFrame.Toggle()
    assert(not window():IsShown(), "hidden")
    ns.db.statsFolded = false
    ns.StatsFrame.Toggle()
    eq(ns.StatsFrame.IsFolded(), false, "full, as saved")
    ns.StatsFrame.Toggle()
    ns.db.statsFolded = true
    ns.StatsFrame.Toggle()
    eq(ns.StatsFrame.IsFolded(), true, "folded, as saved")
end)

test("a named tab unfolds a folded window on that tab and saves it", function()
    local opens = { { ns.StatsFrame.OpenStats, "statsPage" }, { ns.StatsFrame.OpenCatalog, "catalogPage" },
        { ns.StatsFrame.OpenBest, "bestPage" } }
    ns.StatsFrame.OpenStats() -- full, so each fold below folds
    for _, open in ipairs(opens) do
        fold()
        eq(ns.StatsFrame.IsFolded(), true, "folded first")
        open[1]()
        eq(ns.StatsFrame.IsFolded(), false, open[2] .. ": unfolded")
        assert(window()[open[2]]:IsShown(), open[2] .. ": on its tab")
        eq(ns.db.statsFolded, false, open[2] .. ": saved")
    end
end)

test("a closed window saved folded opens full on the named tab, never the compact view first", function()
    fold()
    window():Hide()
    eq(ns.db.statsFolded, true, "saved folded")
    local compactShows = counting(ns.StatsCompact, "ResetScroll", function()
        ns.StatsFrame.OpenCatalog()
    end)
    eq(compactShows, 0, "the compact view never showed")
    eq(ns.StatsFrame.IsFolded(), false, "full")
    assert(window().catalogPage:IsShown(), "on the catalog")
    eq(ns.db.statsFolded, false, "saved full")
end)

test("the window's name leaves the Escape list while folded and is in it once after an unfold", function()
    eq(escapeEntries(), 1, "full: in the list")
    for _ = 1, 3 do
        fold()
        eq(escapeEntries(), 0, "folded: out")
        fold()
        eq(escapeEntries(), 1, "full: in it once")
    end
    window():Hide()
    ns.db.statsFolded = true
    ns.StatsFrame.Toggle()
    eq(escapeEntries(), 0, "opened folded: out")
    fold()
end)

test("OnScreen moves a rectangle by the least that puts it on the screen", function()
    local OnScreen = ns.StatsFrame.OnScreen
    local function at(...)
        return table.concat({ OnScreen(...) }, " ")
    end
    eq(at(100, 700, 580, 736, 1920, 1080), "100 736", "below the bottom: up")
    eq(at(1500, 900, 580, 736, 1920, 1080), "1340 900", "past the right: left")
    eq(at(100, 1200, 580, 736, 1920, 1080), "100 1080", "above the top: down")
    eq(at(-50, 900, 580, 736, 1920, 1080), "0 900", "past the left: right")
    eq(at(100, 900, 580, 736, 1920, 1080), "100 900", "inside: as it is")
    eq(at(100, 900, 3000, 2000, 1920, 1080), "0 1080", "larger than the screen: its top-left corner on it")
end)

test("a saved place below the screen comes back when the window is created and shown, and is saved again", function()
    ns.db.statsPos = { "TOPLEFT", "BOTTOMLEFT", 100, -50 }
    ns.db.statsFolded = false
    login_with(OneKeyFishingDB, OneKeyFishingCharDB, false, true)
    ns.StatsFrame.Toggle()
    local tabs = window().Tabs[1]:GetHeight() - 2 -- the tab row below the window, its top 2 px inside
    eq(window():GetTop(), window():GetHeight() + tabs, "on the screen, the tabs below it too")
    eq(ns.db.statsPos[4], window():GetHeight() + tabs, "saved again")
    eq(ns.db.statsPos[3], 100, "the left edge kept")
end)

test("an unfold near the bottom of the screen moves the full window up onto it, its tabs too", function()
    window().Tabs[1]:SetHeight(32) -- the panel tab's height in the game; its top 2 px inside the window
    fold()
    drag(100, 150)
    fold()
    eq(window():GetTop(), window():GetHeight() + 30, "moved up by what stuck out, the tabs below it included")
    eq(ns.db.statsPos[4], window():GetHeight() + 30, "the place saved")
end)

test("a saved place of another shape reads as the default place", function()
    window():Hide()
    ns.db.statsPos = { "NOWHERE", 1 }
    login_with(OneKeyFishingDB, OneKeyFishingCharDB, false, true)
    ns.StatsFrame.Toggle()
    eq(window():GetTop(), 1080 / 2 + 736 / 2, "the default place's top")
    eq(window():GetLeft(), (1920 - window():GetWidth()) / 2, "centered")
end)
