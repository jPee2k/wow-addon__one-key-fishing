-- Receipt.lua (spec 035, User Story 3): the snapshot's wait. A character that logged out while the snapshot was
-- pending continues it; many unknown items are asked for 20 per frame step; items whose data never comes are valued
-- after 30 s by what is known and listed.

local FISH, PRICED = 6291, 30001
local UNKNOWN = 25 -- item IDs 30001 to 30025, none known to the client
local wall = 1800000000
time = function() return wall end

item_prices[FISH] = 10
player_map_id = 1415

local items, unpriced = { [FISH] = 5 }, { [FISH] = 3 }
for itemID = PRICED, PRICED + UNKNOWN - 1 do
    item_info_missing[itemID] = true
    items[itemID], unpriced[itemID] = 1, 1
end
local function pending_bucket()
    local bucket = { casts = 40, catches = 30, misses = 10, modeTime = 600, castTime = 300, items = {}, unpriced = {},
        worth = 20, worthItems = { [FISH] = 20 }, talentWorth = 0 } -- two Fish were caught and recorded since
    for itemID, count in pairs(items) do
        bucket.items[itemID] = count
    end
    for itemID, count in pairs(unpriced) do
        bucket.unpriced[itemID] = count
    end
    return bucket
end
login_with({
    priceRule = 2,
    prices = { [PRICED] = { price = 700, quantity = 10, lots = 5, time = wall - 60 } }, -- one of them has a price
}, {
    stats = { total = pending_bucket(), zones = { ["1415:"] = pending_bucket() } },
    receipt = { snapshot = "pending", open = {}, missing = {} },
}, true, false)

local Stats = ns.Stats

test("a pending snapshot loaded from the saved tables is not copied again", function()
    eq(ns.charDB.receipt.snapshot, "pending", "still pending")
    eq(Stats.GetTotal().unpriced[FISH], 3, "the old pieces as saved, not the count of today")
    eq(Stats.GetValue(Stats.GetTotal()), 20 + 3 * 10 + 700, "recorded, old Fish at today's price, the priced item")
end)

-- Review round 3: C_Item.GetItemInfo asks the server for an item that is not cached, so the looks of the run must
-- not call it for the unknown items: only the paced requests go out.
local unpacedQueries = 0
local GetItemInfo = C_Item.GetItemInfo
C_Item.GetItemInfo = function(itemID)
    if item_info_missing[itemID] then
        unpacedQueries = unpacedQueries + 1
    end
    return GetItemInfo(itemID)
end

test("the unknown items are asked for 20 per frame step", function()
    item_load_requests = {}
    unpacedQueries = 0
    local held, After = {}, C_Timer.After
    C_Timer.After = function(delay, fn) -- holds the next frame back
        if delay == 0 then
            table.insert(held, fn)
        else
            After(delay, fn)
        end
    end
    advance(1) -- the receipt's start, 2 s after the first loading screen
    C_Timer.After = After
    eq(#item_load_requests, 20, "the first step")
    for _, fn in ipairs(held) do
        fn()
    end
    eq(#item_load_requests, UNKNOWN, "the rest with the next frame")
end)

-- Final review: an item whose data has not come within the wait is not written down without its vendor price. Its
-- old pieces keep reading at today's prices, as before the update, and are valued when the data comes.
test("the data does not come within 30 s: the known items are valued, the others keep waiting", function()
    advance(28)
    eq(ns.charDB.receipt.snapshot, "pending", "29 s after the start it still waits")
    eq(unpacedQueries, 0, "the run's looks sent no item query of their own")
    wall = wall + 30
    advance(2)
    eq(ns.charDB.receipt.snapshot, wall, "done")
    local total = Stats.GetTotal()
    eq(total.worth, 20 + 3 * 10, "the Fish recorded before and the old Fish valued now")
    eq(total.worthItems[PRICED], nil, "an item without its data is not written down")
    eq(total.unpriced[PRICED], 1, "it keeps its old piece apart")
    eq(total.unpriced[FISH], nil, "a valued item leaves the old pieces")
    eq(Stats.GetValue(total), 20 + 3 * 10 + 700, "the waiting items read at today's prices, as before the update")
    eq(#ns.charDB.receipt.missing, UNKNOWN, "every item that waits for its data is listed")
    eq(ns.charDB.receipt.missing[1], PRICED, "sorted")
    eq(ns.charDB.receipt.missing[UNKNOWN], PRICED + UNKNOWN - 1, "to the last")
    eq(Stats.GetValue(Stats.GetZones()["1415:"]), 750, "the zone too")
end)

test("when an item's data comes it is valued once with its vendor price and leaves the list", function()
    item_info_missing[PRICED + 1] = nil
    item_prices[PRICED + 1] = 400
    local version = Stats.GetVersion()
    fire("GET_ITEM_INFO_RECEIVED", PRICED + 1, true)
    local total = Stats.GetTotal()
    eq(total.worthItems[PRICED + 1], 400, "recorded at the vendor price")
    eq(total.unpriced[PRICED + 1], nil, "no longer apart")
    eq(Stats.GetItemValue(Stats.GetZones()["1415:"], PRICED + 1), 400, "in the zone too")
    eq(#ns.charDB.receipt.missing, UNKNOWN - 1, "it left the list")
    assert(Stats.GetVersion() > version, "the version moved")
    eq(Stats.GetValue(total), 750 + 400, "the total")
    item_prices[PRICED + 1] = 9000
    eq(Stats.GetValue(total), 750 + 400, "then fixed: a later price moves nothing")
    fire("GET_ITEM_INFO_RECEIVED", PRICED + 1, true)
    eq(Stats.GetValue(total), 750 + 400, "a second event values nothing twice")
end)

test("the report names the items that wait", function()
    local lines = table.concat(Stats.DescribeReceipt(), " | ")
    assert(lines:find("waiting for item data: " .. PRICED .. ", " .. (PRICED + 2), 1, true), lines)
end)

test("Reset all drops the waiting items with everything else", function()
    Stats.ResetAll()
    eq(#ns.charDB.receipt.missing, 0, "no list")
    eq(Stats.GetTotal().unpriced, nil, "no old pieces")
    item_info_missing[PRICED] = nil
    fire("GET_ITEM_INFO_RECEIVED", PRICED, true)
    eq(Stats.GetValue(Stats.GetTotal()), 0, "nothing comes back")
end)
