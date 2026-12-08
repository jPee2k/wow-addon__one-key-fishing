-- Spec 036, review round 1: the feature adds two files (Catalog/BestCatches.lua, UI/StatsCompact.lua), and the game
-- loads a new file only after a restart. A player who updates while the game runs and only reloads the interface has
-- UI/StatsFrame.lua new and the two missing. Nothing may break then: the window opens on every tab with the all-time
-- catch by count, it has no fold, and fishing mode opens nothing.

local FISH, EEL = 6291, 6303
item_prices[FISH], item_prices[EEL] = 10, 30

local files = {}
for _, file in ipairs(TOC_FILES) do
    if not file:find("BestCatches.lua", 1, true) and not file:find("StatsCompact.lua", 1, true) then
        table.insert(files, file)
    end
end
assert(#files == #TOC_FILES - 2, "the TOC lists both new files")
load_files(files)
ns.SeedData = { epoch = 0, built = "", build = "", absorbed = {}, resets = {}, cells = {} }
fire("ADDON_LOADED", "OneKeyFishing")
fire("PLAYER_LOGIN")
fire("PLAYER_ENTERING_WORLD", false, true) -- a /reload
check_no_errors()

local L = ns.L

test("fishing mode opens nothing and raises no error", function()
    ns.Mode.IsActive = function() return true end
    ns.Fire("MODE_CHANGED", true)
    eq(_G.OneKeyFishingStatsFrame, nil, "no window created")
    fish_cast({ { FISH, 3 } })
    fish_cast({ { EEL, 1 } })
    ns.Fire("MODE_CHANGED", false)
    check_no_errors()
end)

test("the window opens with the all-time catch by count, without the fold and the list's buttons", function()
    ns.db.statsFolded = true -- saved by the new version on another character
    ns.StatsFrame.Toggle()
    local window = _G.OneKeyFishingStatsFrame
    assert(window:IsShown(), "shown")
    eq(ns.StatsFrame.IsFolded(), false, "full")
    assert(not window.fold:IsShown(), "no fold button")
    assert(not window.orderButton:IsShown() and not window.bucketButton:IsShown(), "no list buttons")
    tick(window)
    eq(window.itemsHeader.text, L["Best catches (all time)"], "the title")
    eq(window.itemLines[1].itemID, FISH, "the most caught first")
    eq(window.itemLines[2].itemID, EEL, "then the other")
    window.itemLines[1].scripts.OnEnter(window.itemLines[1])
    eq(tooltip_item, FISH, "the line's tooltip")
    ns.StatsFrame.Fold(true)
    eq(ns.StatsFrame.IsFolded(), false, "no fold")
    check_no_errors()
end)

test("every named tab opens", function()
    ns.StatsFrame.OpenCatalog()
    ns.StatsFrame.OpenBest()
    ns.StatsFrame.OpenStats()
    assert(_G.OneKeyFishingStatsFrame.statsPage:IsShown(), "on the statistics")
    check_no_errors()
end)
