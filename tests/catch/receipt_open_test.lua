-- Receipt.lua (spec 035, User Story 2): a catch whose item has no fresh reliable auction price stays open in a saved
-- group and takes the first reliable price that comes after it, once; after 7 days it is closed as it was recorded.
-- The addon's own scan is the price source here (receipt_auctionator_test.lua has Auctionator's ages).

local FISH, EEL, AWAY, BOUND, JUNK = 6291, 6303, 6522, 13926, 7974
local DAY = 86400
local wall = 1800000000
time = function() return wall end

item_prices[FISH], item_prices[EEL], item_prices[AWAY], item_prices[BOUND], item_prices[JUNK] = 10, 30, 10, 10, 10
item_bind[BOUND] = 1 -- bind on pickup: it cannot be sold at auction
item_quality[JUNK] = 0 -- poor
player_map_id = 1415

-- A character that was away: two pieces caught two days ago with an old price are still open, and a fresh price was
-- learned meanwhile (on another character: prices are the account's).
local caught = wall - 2 * DAY
local function saved_bucket()
    return { casts = 1, catches = 1, misses = 0, modeTime = 60, castTime = 30, items = { [AWAY] = 2 }, worth = 20,
        worthItems = { [AWAY] = 20 }, talentWorth = 0 }
end
login_with({
    priceRule = 2, -- Auction.lua drops the prices of an older price rule at the login
    prices = { [AWAY] = { price = 70, quantity = 10, lots = 5, time = wall - 3600 } },
}, {
    stats = { total = saved_bucket(), zones = { ["1415:"] = saved_bucket() } },
    receipt = { snapshot = "none", missing = {}, open = {
        { i = AWAY, z = "1415:", d = math.floor(caught / DAY), s = caught - 600, n = 2, v = 20, tn = 0, tv = 0,
            t = caught },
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

local function pass(seconds)
    wall = wall + seconds
end

-- A reliable own auction price `age` seconds old; `lots` 1 makes it one on few lots.
local function scanned(itemID, price, age, lots)
    ns.db.prices[itemID] = { price = price, quantity = lots == 1 and 2 or 10, lots = lots or 5,
        time = wall - (age or 0) }
end

local function fresh_start()
    Stats.ResetAll()
    wipe(ns.db.prices)
    wipe(ns.db.priceScans)
end

test("a price learned while the character was away re-prices the open catch 2 s after the login", function()
    eq(#open(), 1, "one second after the login the group still waits")
    eq(total(), 20, "at the recorded value")
    advance(2)
    eq(#open(), 0, "the group is closed")
    eq(total(), 140, "the total at the fresh price")
    eq(Stats.GetValue(Stats.GetZones()["1415:"]), 140, "the zone of the catch")
    eq(Stats.GetItemValue(Stats.GetTotal(), AWAY), 140, "the item's value")
    eq(Stats.GetValue(Stats.GetSession()), 0, "the new session did not make that catch")
end)

test("a reliable price of an hour ago: the catch is closed at once", function()
    fresh_start()
    scanned(FISH, 50, 3600)
    fish_cast({ { FISH, 2 } })
    eq(#open(), 0, "closed")
    eq(total(), 100, "at the auction price")
end)

test("a price of 25 hours ago, no price, and a fresh price on few lots each leave the catch open", function()
    fresh_start()
    scanned(FISH, 50, 25 * 3600)
    fish_cast({ { FISH, 2 } })
    eq(#open(), 1, "an old price")
    eq(open()[1].n, 2, "its pieces")
    eq(open()[1].v, 100, "recorded at the price known at the catch")
    eq(open()[1].t, wall, "the time of the catch")
    eq(open()[1].a, nil, "no Auctionator age for an own price")
    fish_cast({ { EEL, 1 } })
    eq(#open(), 2, "no auction price at all")
    eq(open()[2].v, 30, "recorded at the vendor price")
    fresh_start()
    scanned(EEL, 400, 60, 1)
    fish_cast({ { EEL, 1 } })
    eq(#open(), 1, "a fresh price on few lots is no price to close on")
    eq(total(), 30, "the vendor price stands meanwhile")
end)

test("auction prices off, a bound item and junk are closed at once", function()
    fresh_start()
    Prices.SetAuctionPrices(false)
    fish_cast({ { FISH, 1 } })
    eq(#open(), 0, "auction prices off")
    Prices.SetAuctionPrices(true)
    fish_cast({ { BOUND, 1 } })
    eq(#open(), 0, "an item that cannot be sold at auction")
    fish_cast({ { JUNK, 1 } })
    eq(#open(), 0, "junk")
    eq(total(), 30, "all three are in the sums")
end)

test("groups: one per item, zone, day and session", function()
    fresh_start()
    fish_cast({ { FISH, 2 } })
    pass(60)
    fish_cast({ { FISH, 3 } })
    eq(#open(), 1, "the same item, zone, day and session: one group")
    eq(open()[1].n, 5, "its pieces")
    eq(open()[1].v, 50, "its value")
    eq(open()[1].t, wall, "the time of its last catch")
    fish_cast({ { EEL, 1 } })
    eq(#open(), 2, "another item")
    with({ { _G, "sub_zone", "Crystal Lake" } }, function()
        fire("ZONE_CHANGED")
        fish_cast({ { FISH, 1 } })
        eq(#open(), 3, "another zone")
        eq(open()[3].z, "1415:Crystal Lake", "its zone key")
    end)
    fire("ZONE_CHANGED")
    pass(DAY)
    fish_cast({ { FISH, 1 } })
    eq(#open(), 4, "another day")
    pass(10)
    enter_world(true, false) -- a login: a new session
    fish_cast({ { FISH, 1 } })
    eq(#open(), 5, "another session")
    eq(open()[5].s, ns.charDB.session.started, "its session")
    eq(Stats.OpenPieces(), 5 + 1 + 1 + 1 + 1, "the pieces of every open group")
end)

test("the Luremaster pieces of an open catch are kept with the group", function()
    fresh_start()
    Stats.private.Record(FISH, 3, 1)
    eq(open()[1].tn, 1, "the talent's pieces")
    eq(open()[1].tv, 10, "their value")
    pass(60)
    scanned(FISH, 80, 0)
    ns.Fire("PRICES_CHANGED")
    eq(Stats.GetTalentValue(Stats.GetTotal()), 80, "the extras re-priced with the catch")
    eq(total(), 240, "the catch")
end)

test("the first newer reliable price re-prices the group once, up; a second one changes nothing", function()
    fresh_start()
    scanned(FISH, 50, 25 * 3600)
    fish_cast({ { FISH, 2 } })
    ns.Fire("PRICES_CHANGED")
    eq(#open(), 1, "the old price is not newer than the catch")
    eq(total(), 100, "nothing changed")
    pass(3600)
    scanned(FISH, 80, 0)
    local version = Stats.GetVersion()
    ns.Fire("PRICES_CHANGED")
    eq(#open(), 0, "closed")
    eq(Stats.GetVersion(), version + 1, "the version moved once")
    for name, bucket in pairs(buckets()) do
        eq(Stats.GetValue(bucket), 160, name .. " at the fresh price")
        eq(Stats.GetItemValue(bucket, FISH), 160, name .. " the item")
    end
    pass(3600)
    scanned(FISH, 200, 0)
    version = Stats.GetVersion()
    ns.Fire("PRICES_CHANGED")
    eq(total(), 160, "a closed catch keeps its value")
    eq(Stats.GetVersion(), version, "nothing to do: the version stays")
end)

test("a fresh price below the recorded one re-prices down", function()
    fresh_start()
    scanned(FISH, 50, 25 * 3600)
    fish_cast({ { FISH, 2 } })
    pass(600)
    scanned(FISH, 20, 0)
    ns.Fire("PRICES_CHANGED")
    eq(total(), 40, "down to the fresh price")
    eq(#open(), 0, "closed")
end)

test("a newer price on few lots, and a search with nothing on sale, leave the group open", function()
    fresh_start()
    scanned(FISH, 50, 25 * 3600)
    fish_cast({ { FISH, 2 } })
    pass(600)
    scanned(FISH, 900, 0, 1)
    ns.Fire("PRICES_CHANGED")
    eq(#open(), 1, "few lots")
    eq(total(), 100, "the recorded value stands")
    scanned(FISH, 50, 26 * 3600) -- the old price is back, and the search just now found nothing on sale
    ns.db.priceScans[FISH] = wall
    ns.Fire("PRICES_CHANGED")
    eq(#open(), 1, "nothing on sale")
    eq(total(), 100, "the recorded value stands")
end)

test("after 7 days the group is closed as it was recorded, even with a newer price at hand", function()
    fresh_start()
    scanned(FISH, 50, 25 * 3600)
    fish_cast({ { FISH, 2 } })
    pass(7 * DAY)
    ns.Fire("PRICES_CHANGED")
    eq(#open(), 1, "exactly 7 days: still open")
    pass(1)
    scanned(FISH, 500, 0)
    ns.Fire("PRICES_CHANGED")
    eq(#open(), 0, "closed")
    eq(total(), 100, "at the recorded value")
end)

test("a group of an earlier session changes its zone and the total, not the running session", function()
    fresh_start()
    scanned(FISH, 50, 25 * 3600)
    fish_cast({ { FISH, 2 } })
    pass(10)
    enter_world(true, false) -- a login: a new session
    eq(Stats.GetValue(Stats.GetSession()), 0, "the new session")
    pass(600)
    scanned(FISH, 80, 0)
    ns.Fire("PRICES_CHANGED")
    eq(total(), 160, "the total")
    eq(Stats.GetValue(Stats.GetCurrentZone()), 160, "the zone")
    eq(Stats.GetValue(Stats.GetSession()), 0, "the running session did not make the catch")
end)

test("the zone of the group is the catch's, not the one the character stands in", function()
    fresh_start()
    scanned(FISH, 50, 25 * 3600)
    fish_cast({ { FISH, 2 } })
    local zoneA = Stats.GetCurrentZone()
    with({ { _G, "sub_zone", "Crystal Lake" } }, function()
        fire("ZONE_CHANGED")
        pass(600)
        scanned(FISH, 80, 0)
        ns.Fire("PRICES_CHANGED")
        eq(Stats.GetValue(zoneA), 160, "the zone of the catch")
        eq(Stats.GetValue(Stats.GetCurrentZone()), 0, "the zone the character stands in")
    end)
    fire("ZONE_CHANGED")
end)

test("with auction prices off nothing is re-priced; the switch back on runs the check", function()
    fresh_start()
    scanned(FISH, 50, 25 * 3600)
    fish_cast({ { FISH, 2 } })
    Prices.SetAuctionPrices(false)
    pass(600)
    scanned(FISH, 80, 0)
    ns.Fire("PRICES_CHANGED")
    eq(#open(), 1, "the group waits while the switch is off")
    eq(total(), 100, "at its recorded value")
    Prices.SetAuctionPrices(true) -- SETTINGS_CHANGED("auctionPrices")
    eq(#open(), 0, "closed by the check of the switch")
    eq(total(), 160, "at the fresh price")
end)

test("no auction request was sent by any of this (FR-011, FR-023)", function()
    eq(#auction_requests, 0, "no request")
    eq(#auction_queries, 0, "no search query")
end)

-- Review round 1: the Value row's line counts only the pieces that can still take a price.
test("OpenPieces leaves out what no price can reach: auction prices off, a group past its 7 days", function()
    fresh_start()
    scanned(FISH, 50, 25 * 3600)
    fish_cast({ { FISH, 2 } })
    eq(Stats.OpenPieces(), 2, "two pieces wait")
    Prices.SetAuctionPrices(false)
    eq(#open(), 1, "the group is kept")
    eq(Stats.OpenPieces(), 0, "but nothing waits while auction prices are off")
    Prices.SetAuctionPrices(true)
    eq(Stats.OpenPieces(), 2, "they wait again")
    pass(7 * DAY + 1)
    eq(#open(), 1, "no check ran yet: the group is still stored")
    eq(Stats.OpenPieces(), 0, "but its 7 days are over")
end)
