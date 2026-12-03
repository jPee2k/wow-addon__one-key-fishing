-- Receipt.lua (spec 035, User Story 4): a catch of an item the client has no data for is kept open, the data is asked
-- for, and the catch takes its price when the data comes; then it follows the rule of any other catch.

local HIDDEN, OTHER = 19808, 6291
local DAY = 86400
local wall = 1800000000
time = function() return wall end

item_prices[OTHER] = 10
player_map_id = 1415

-- A character that logged out with a catch of an unknown item still open (the data had not come).
local caught = wall - 3600
local function saved_bucket()
    return { casts = 1, catches = 1, misses = 0, modeTime = 60, castTime = 30, items = { [HIDDEN] = 1 }, worth = 0,
        worthItems = { [HIDDEN] = 0 }, talentWorth = 0 }
end
item_info_missing[HIDDEN] = true
login_with({ priceRule = 2 }, {
    stats = { total = saved_bucket(), zones = { ["1415:"] = saved_bucket() } },
    receipt = { snapshot = "none", missing = {}, open = {
        { i = HIDDEN, z = "1415:", d = math.floor(caught / DAY), s = caught - 600, n = 1, v = 0, tn = 0, tv = 0,
            t = caught, u = true },
    } },
}, true, false)

local Stats, Prices = ns.Stats, ns.Prices

local function open()
    return ns.charDB.receipt.open
end

local function total()
    return Stats.GetValue(Stats.GetTotal())
end

local function buckets()
    return { session = Stats.GetSession(), zone = Stats.GetCurrentZone(), total = Stats.GetTotal() }
end

local function asked(itemID)
    local count = 0
    for _, id in ipairs(item_load_requests) do
        count = count + (id == itemID and 1 or 0)
    end
    return count
end

-- The item's data comes: the client knows it from now on, with this vendor price.
local function data_comes(itemID, vendor, event)
    item_info_missing[itemID] = nil
    item_prices[itemID] = vendor
    fire(event or "GET_ITEM_INFO_RECEIVED", itemID, true)
end

local function fresh_start()
    Stats.ResetAll()
    wipe(ns.db.prices)
    item_info_missing[HIDDEN] = true
    item_prices[HIDDEN] = nil
    item_load_requests = {}
end

test("after a login the data of a still unknown item is asked for again", function()
    eq(asked(HIDDEN), 0, "not yet, one second after the login")
    advance(2)
    eq(asked(HIDDEN), 1, "asked for with the receipt's start")
    eq(#open(), 1, "the catch still waits")
    eq(open()[1].u, true, "as an unknown item")
    Prices.SetAuctionPrices(false)
    data_comes(HIDDEN, 250)
    eq(#open(), 0, "auction prices off: closed once the vendor price is known")
    eq(total(), 250, "the saved catch took the vendor price")
    eq(Stats.GetValue(Stats.GetZones()["1415:"]), 250, "in its zone too")
    eq(Stats.GetValue(Stats.GetSession()), 0, "the new session did not make that catch")
    Prices.SetAuctionPrices(true)
end)

test("a catch of an unknown item is recorded at what is known, is open, and its data is asked for", function()
    fresh_start()
    fish_cast({ { HIDDEN, 2 } })
    eq(total(), 0, "no vendor price is known yet")
    eq(#open(), 1, "open")
    eq(open()[1].u, true, "marked unknown")
    eq(open()[1].n, 2, "its pieces")
    eq(asked(HIDDEN), 1, "the data is asked for")
    eq(Stats.OpenPieces(), 0, "it waits for its data, not for a price: the Value row's line leaves it out")
end)

test("an event for another item changes nothing", function()
    local version = Stats.GetVersion()
    fire("GET_ITEM_INFO_RECEIVED", OTHER, true)
    fire("ITEM_DATA_LOAD_RESULT", OTHER, true)
    eq(#open(), 1, "the group waits")
    eq(Stats.GetVersion(), version, "nothing changed")
end)

test("the data comes: the catch takes the vendor price and, with no fresh auction price, stays open", function()
    data_comes(HIDDEN, 40, "ITEM_DATA_LOAD_RESULT")
    for name, bucket in pairs(buckets()) do
        eq(Stats.GetValue(bucket), 80, name .. " at the vendor price")
    end
    eq(#open(), 1, "open for a fresh auction price")
    eq(open()[1].u, nil, "no longer unknown")
    eq(open()[1].v, 80, "the group's value follows")
    wall = wall + 600
    ns.db.prices[HIDDEN] = { price = 300, quantity = 10, lots = 5, time = wall }
    ns.Fire("PRICES_CHANGED")
    eq(#open(), 0, "closed by the fresh price")
    eq(total(), 600, "at the fresh price")
end)

test("the data comes with a fresh reliable auction price at hand: closed at once at that price", function()
    fresh_start()
    ns.db.prices[HIDDEN] = { price = 500, quantity = 10, lots = 5, time = wall - 60 }
    fish_cast({ { HIDDEN, 1 } })
    eq(total(), 500, "recorded at the auction price, the vendor price unknown")
    eq(#open(), 1, "open as an unknown item")
    data_comes(HIDDEN, 900)
    eq(#open(), 0, "closed")
    eq(total(), 900, "the higher of the two, now that both are known")
end)

-- Review round 2: one group per item, zone, day and session, also when the data came between two catches.
test("a later catch of the same item joins its group; the data's event values every piece", function()
    fresh_start()
    fish_cast({ { HIDDEN, 1 } })
    item_info_missing[HIDDEN] = nil -- the data is there, but its event has not come yet
    item_prices[HIDDEN] = 40
    fish_cast({ { HIDDEN, 1 } })
    eq(#open(), 1, "one group")
    eq(open()[1].n, 2, "with both pieces")
    fire("GET_ITEM_INFO_RECEIVED", HIDDEN, true)
    eq(total(), 80, "both pieces at the vendor price")
    eq(#open(), 1, "still one group, open for a fresh auction price")
    eq(open()[1].u, nil, "no longer unknown")
end)

-- Review round 2: the data may come after a reliable price newer than the catch. The catch takes that price and is
-- closed with it; a later price is not a second re-pricing.
test("the data comes when a price newer than the catch is already known: valued at it and closed", function()
    fresh_start()
    fish_cast({ { HIDDEN, 2 } })
    wall = wall + DAY
    ns.db.prices[HIDDEN] = { price = 300, quantity = 10, lots = 5, time = wall } -- a scan the day after
    wall = wall + 2 * DAY
    data_comes(HIDDEN, 40)
    eq(total(), 600, "at the price that came after the catch")
    eq(#open(), 0, "closed: it is no fresh price, but it is newer than the catch")
    wall = wall + DAY
    ns.db.prices[HIDDEN] = { price = 900, quantity = 10, lots = 5, time = wall }
    ns.Fire("PRICES_CHANGED")
    eq(total(), 600, "a later price is not a second re-pricing")
end)

-- Review round 3: recorded without a vendor price, an unknown item's catch is not closed "as recorded" by its 7
-- days: after a long absence the data comes seconds after the login.
test("past its 7 days an unknown item's group still waits for its data, then is valued and closed", function()
    fresh_start()
    fish_cast({ { HIDDEN, 3 } })
    wall = wall + 7 * DAY + 1
    ns.Fire("PRICES_CHANGED")
    eq(#open(), 1, "it waits for the data")
    eq(total(), 0, "nothing is known yet")
    data_comes(HIDDEN, 40)
    eq(total(), 120, "valued once the vendor price is known")
    eq(#open(), 0, "and closed: its 7 days are over, no fresh price is waited for")
end)

-- Review round 4: the wait for the data has an end, or a group whose data never comes would stay for good and a new
-- one would join it with every day of fishing. Past its 7 days the data gets the 30 s the snapshot gives it.
test("past its 7 days the data gets 30 s to come; without it the group is closed as it is", function()
    fresh_start()
    fish_cast({ { HIDDEN, 3 } })
    advance(120)
    ns.Fire("PRICES_CHANGED")
    eq(#open(), 1, "within its 7 days it waits, however long the session")
    wall = wall + 7 * DAY + 1
    ns.Fire("PRICES_CHANGED")
    eq(#open(), 1, "the first check past them starts the last wait")
    advance(29)
    eq(#open(), 1, "29 s later it still waits")
    advance(2)
    eq(#open(), 0, "after 30 s it is closed")
    eq(total(), 0, "at what was known")
    data_comes(HIDDEN, 40)
    eq(total(), 0, "data that comes later changes nothing")
end)
