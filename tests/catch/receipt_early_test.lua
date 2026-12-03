-- Receipt.lua (spec 035, second review of the final fix): before the login's own run (2 s after the first loading
-- screen) the receipt touches no open catch. An item data event while the addons load (another addon asked for an
-- item) or an early price notice comes before Auctionator's prices are ready and before the session is made.

local FISH, HIDDEN = 6291, 19808
local DAY = 86400
local wall = 1800000000
time = function() return wall end

item_prices[FISH], item_prices[HIDDEN] = 10, 40
player_map_id = 1415

local caught = wall - DAY
local function bucket()
    return { casts = 2, catches = 2, misses = 0, modeTime = 60, castTime = 30, items = { [FISH] = 2, [HIDDEN] = 1 },
        worth = 100, worthItems = { [FISH] = 100, [HIDDEN] = 0 }, talentWorth = 0 }
end
OneKeyFishingDB = { priceRule = 2, prices = { [FISH] = { price = 80, quantity = 10, lots = 5, time = wall - 60 } } }
OneKeyFishingCharDB = {
    stats = { total = bucket(), zones = { ["1415:"] = bucket() } },
    session = { casts = 0, catches = 0, misses = 0, modeTime = 0, castTime = 0, items = {}, started = caught - 600 },
    receipt = { snapshot = "none", missing = {}, open = {
        { i = FISH, z = "1415:", d = math.floor(caught / DAY), s = caught - 600, n = 2, v = 100, tn = 0, tv = 0,
            t = caught },
        { i = HIDDEN, z = "1415:", d = math.floor(caught / DAY), s = caught - 600, n = 1, v = 0, tn = 0, tv = 0,
            t = caught, u = true },
    } },
}
load_files(TOC_FILES)
ns.SeedData = { epoch = 0, built = "", build = "", absorbed = {}, resets = {}, cells = {} }

local Stats = ns.Stats

test("an item data event before the addon's own ADDON_LOADED (no saved data yet) raises no error", function()
    fire("GET_ITEM_INFO_RECEIVED", FISH, true)
    fire("ITEM_DATA_LOAD_RESULT", HIDDEN, true)
    check_no_errors()
end)

fire("ADDON_LOADED", "OneKeyFishing")

test("an item data event and a price notice before the login change no open catch", function()
    fire("GET_ITEM_INFO_RECEIVED", HIDDEN, true)
    fire("GET_ITEM_INFO_RECEIVED", FISH, true)
    ns.Fire("PRICES_CHANGED")
    eq(#ns.charDB.receipt.open, 2, "both groups wait")
    eq(ns.charDB.receipt.open[2].u, true, "the unknown item still waits for its data")
    eq(ns.charDB.stats.total.worth, 100, "nothing re-priced")
    check_no_errors()
end)

test("a catch of a known item before the login's run touches no other open catch", function()
    fire("PLAYER_LOGIN")
    fire("PLAYER_ENTERING_WORLD", true, false)
    ns.Mode.IsActive = function() return true end
    ns.Fire("FISHING_CAST_START", 7620)
    advance(1) -- one second into the session: the run has not come yet
    loot = { fishing = true, items = { { HIDDEN, 1 } } }
    fire("LOOT_READY") -- the catch of a known item whose earlier catch waits for its data
    loot = nil
    eq(ns.charDB.receipt.open[1].n, 2, "the Fish's group waits, not re-priced yet")
    eq(ns.charDB.receipt.open[1].v, 100, "at its recorded value")
    eq(ns.charDB.receipt.open[2].u, true, "the earlier catch still waits: the run will value it")
    ns.Fire("FISHING_CAST_STOP", 7620)
end)

test("the login's run then does it", function()
    advance(3)
    eq(#ns.charDB.receipt.open, 2, "the Fish was re-priced; both catches of the hidden item wait for an auction price")
    eq(ns.charDB.receipt.open[1].u, nil, "the earlier one has its value")
    eq(Stats.GetItemValue(Stats.GetTotal(), FISH), 160, "the Fish at its newer price")
    eq(Stats.GetItemValue(Stats.GetTotal(), HIDDEN), 2 * 40, "the hidden item's two pieces at its vendor price")
    check_no_errors()
end)
