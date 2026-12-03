-- Spec 035, review round 1: the feature adds a file (Catch/Receipt.lua), and the game loads a new file only after a
-- restart. A player who updates while the game runs and only reloads the interface has every other file new and
-- that one missing. Nothing may break then: the counts are kept, the values read at today's prices as before the
-- update, the window opens, and the next full login values everything.

local FISH, EEL = 6291, 6303

item_prices[FISH], item_prices[EEL] = 10, 30
player_map_id = 1415

local files = {}
for _, file in ipairs(TOC_FILES) do
    if not file:find("Receipt.lua", 1, true) then
        table.insert(files, file)
    end
end
assert(#files == #TOC_FILES - 1, "the TOC lists Catch/Receipt.lua")
load_files(files)
ns.SeedData = { epoch = 0, built = "", build = "", absorbed = {}, resets = {}, cells = {} }
fire("ADDON_LOADED", "OneKeyFishing")
fire("PLAYER_LOGIN")
fire("PLAYER_ENTERING_WORLD", false, true) -- a /reload
check_no_errors()

local Stats = ns.Stats

test("a catch with two loot slots counts both items", function()
    fish_cast({ { FISH, 2 }, { EEL, 1 } })
    check_no_errors()
    local buckets = { session = Stats.GetSession(), zone = Stats.GetCurrentZone(), total = Stats.GetTotal() }
    for name, bucket in pairs(buckets) do
        eq(bucket.items[FISH], 2, name .. " the first slot")
        eq(bucket.items[EEL], 1, name .. " the second slot")
    end
end)

test("the values read at today's prices, as before the update", function()
    eq(Stats.GetValue(Stats.GetTotal()), 2 * 10 + 30, "the total")
    eq(Stats.GetItemValue(Stats.GetTotal(), EEL), 30, "an item")
    eq(Stats.GetTalentValue(Stats.GetTotal()), 0, "no talent pieces")
    with({ { item_prices, FISH, 100 } }, function()
        eq(Stats.GetValue(Stats.GetTotal()), 2 * 100 + 30, "it follows the prices")
    end)
    eq(Stats.OpenPieces(), 0, "nothing waits")
end)

test("the statistics window opens and shows the value", function()
    ns.StatsFrame.Toggle()
    local window = _G.OneKeyFishingStatsFrame
    assert(window:IsShown(), "shown")
    eq(window.cells.value[3].text, "50c", "the all-time Value")
    check_no_errors()
end)

test("the report's Catch value section asks for a game restart", function()
    local _, report = ns.Debug.Report()
    local section = assert(report:match("%-%- Catch value %-%-\n(.-)\n\n"), "a Catch value section:\n" .. report)
    assert(section:find("Catch/Receipt.lua is not loaded: restart the game", 1, true), section)
    assert(not section:find("!! failed", 1, true), section)
    assert(report:find("-- Auction scan --", 1, true), "the sections after it are there")
end)

-- Review round 2: "Reset all" must not mark the character as looked at, or the catches made until the restart
-- would read 0 and never be valued.
test("Reset all leaves the receipt unlooked: later catches still read at today's prices", function()
    Stats.ResetAll()
    eq(ns.charDB.receipt.snapshot, nil, "no snapshot state")
    fish_cast({ { FISH, 2 } })
    eq(Stats.GetValue(Stats.GetTotal()), 20, "two Fish at today's price")
end)

test("the receipt has not looked at the character: the next full login values every piece", function()
    eq(ns.charDB.receipt.snapshot, nil, "no snapshot state yet")
    eq(Stats.GetTotal().worth, 0, "nothing was recorded") -- a bucket made by this session
end)
