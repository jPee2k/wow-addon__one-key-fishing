-- Prices.IsFresh, IsNewer and Age with Auctionator as the price source (spec 035, research R4): Auctionator gives the
-- age of a price in whole days, no time. The stand-in is set after load_addon(): its presence is read at runtime.

local FISH, EEL, OWN, NOTHING = 6291, 6303, 13926, 7974
local DAY = 86400
local wall = 1800000000
time = function() return wall end

item_prices[FISH], item_prices[EEL], item_prices[OWN] = 10, 10, 10
player_map_id = 1415
load_addon()
advance(3)

local Stats, Prices = ns.Stats, ns.Prices
local prices, ages = {}, {}

local function open()
    return ns.charDB.receipt.open
end

local function use(api)
    Auctionator = api
    wipe(prices)
    wipe(ages)
    Stats.ResetAll()
end

test("Age: Auctionator's age when its price is the one in use for the item", function()
    use(auctionator_api(prices, ages))
    prices[FISH], ages[FISH] = 100, 3
    ns.db.prices[OWN] = { price = 300, quantity = 10, lots = 5, time = wall }
    eq(Prices.Age(FISH), 3, "its age")
    eq(Prices.Age(OWN), nil, "an item priced by the own scan")
    eq(Prices.Age(NOTHING), nil, "an item without a price")
    Auctionator = auctionator_api(prices)
    eq(Prices.Age(FISH), nil, "an API without the age function")
end)

-- Review round 5: Auctionator counts whole days and files a price under the day its code loaded, so a price of
-- minutes ago reads age 1 after midnight (a scan at 23:50, or a session that began before midnight). A price of
-- today or yesterday is fresh; one of two days ago is not.
test("IsFresh: age 0 and age 1 are fresh, age 2 is not; without the age function its price counts as fresh", function()
    use(auctionator_api(prices, ages))
    prices[FISH], ages[FISH] = 100, 0
    eq(Prices.IsFresh(FISH), true, "age 0")
    ages[FISH] = 1
    eq(Prices.IsFresh(FISH), true, "age 1: a price of minutes ago reads so after midnight")
    ages[FISH] = 2
    eq(Prices.IsFresh(FISH), false, "age 2")
    ages[FISH] = nil
    eq(Prices.IsFresh(FISH), false, "a price past its history: no age")
    eq(Prices.IsFresh(NOTHING), false, "no price")
    Auctionator = auctionator_api(prices)
    eq(Prices.IsFresh(FISH), true, "no age function")
    Prices.SetAuctionPrices(false)
    eq(Prices.IsFresh(FISH), false, "auction prices off")
    Prices.SetAuctionPrices(true)
end)

test("a catch at age 0 or 1 is closed; at age 7 it is open and keeps the age", function()
    use(auctionator_api(prices, ages))
    prices[FISH], ages[FISH] = 100, 1
    fish_cast({ { FISH, 1 } })
    eq(#open(), 0, "a price scanned before midnight, caught after it")
    Stats.ResetAll()
    ages[FISH] = 0
    fish_cast({ { FISH, 1 } })
    eq(#open(), 0, "a fresh price")
    eq(Stats.GetValue(Stats.GetTotal()), 100, "recorded at Auctionator's price")
    prices[EEL], ages[EEL] = 40, 7
    fish_cast({ { EEL, 2 } })
    eq(#open(), 1, "a week-old price")
    eq(open()[1].a, 7, "the age at the catch")
    eq(open()[1].v, 80, "recorded at the old price")
end)

test("IsNewer: an age that fell is a newer price, one that only grew is not", function()
    use(auctionator_api(prices, ages))
    prices[FISH] = 100
    ages[FISH] = 0
    eq(Prices.IsNewer(FISH, wall - 60, 7), true, "age 0 right after its search")
    ages[FISH] = 7
    eq(Prices.IsNewer(FISH, wall - 3600, 7), false, "an hour later the age is the same")
    ages[FISH] = 1
    eq(Prices.IsNewer(FISH, wall - 2 * DAY, 7), true, "two days later: refreshed on another character yesterday")
    ages[FISH] = 9
    eq(Prices.IsNewer(FISH, wall - 2 * DAY, 7), false, "two days later the age only grew by them")
    ages[FISH] = 8
    eq(Prices.IsNewer(FISH, wall - 2 * DAY, 7), true, "an age below the old one plus the days: a newer price")
    ages[FISH] = nil
    eq(Prices.IsNewer(FISH, wall - 2 * DAY, 7), false, "a price past its history: no age, not newer")
    eq(Prices.IsNewer(NOTHING, wall - 2 * DAY, 7), false, "no price")
end)

test("IsNewer for a catch whose price was not Auctionator's: its price must be no older than the catch", function()
    use(auctionator_api(prices, ages))
    prices[FISH], ages[FISH] = 100, 0
    eq(Prices.IsNewer(FISH, wall - 60, nil), true, "a price of today")
    ages[FISH] = 1
    eq(Prices.IsNewer(FISH, wall - 60, nil), true, "age 1 may be a price of minutes ago: the day of slack")
    ages[FISH] = 2
    eq(Prices.IsNewer(FISH, wall - 60, nil), false, "a price two days old for a catch of just now")
    ages[FISH] = 3
    eq(Prices.IsNewer(FISH, wall - DAY, nil), false, "a price three days old for a catch of yesterday")
    eq(Prices.IsNewer(FISH, wall - 4 * DAY, nil), true, "the same price for a catch of four days ago")
end)

-- Third review of the final fix: without an age the price alone tells a newer one; the same price waits on.
test("IsNewer without the age function: a changed price closes, the same price waits", function()
    use(auctionator_api(prices))
    prices[FISH] = 100
    eq(Prices.IsNewer(FISH, wall - 60, nil, 100), false, "the price of the catch")
    eq(Prices.IsNewer(FISH, wall - 60, nil, 80), true, "another price")
    eq(Prices.IsNewer(FISH, wall - 60, nil, 0), true, "a price where there was none")
    eq(Prices.IsNewer(FISH, wall - 60, nil, nil), true, "Auctionator was not in use at the catch: its price is taken")
    Prices.SetAuctionPrices(false)
    eq(Prices.IsNewer(FISH, wall - 60, 7), false, "auction prices off")
    Prices.SetAuctionPrices(true)
end)

test("an open catch takes Auctionator's refreshed price once", function()
    use(auctionator_api(prices, ages))
    prices[FISH], ages[FISH] = 40, 7
    fish_cast({ { FISH, 2 } })
    ns.Fire("PRICES_CHANGED")
    eq(#open(), 1, "the same old price: the catch waits")
    eq(Stats.GetValue(Stats.GetTotal()), 80, "at the recorded value")
    prices[FISH], ages[FISH] = 400, 0 -- Auctionator's search of the item
    ns.Fire("PRICES_CHANGED")
    eq(#open(), 0, "closed")
    eq(Stats.GetValue(Stats.GetTotal()), 800, "at the fresh price")
    prices[FISH] = 5000
    ns.Fire("PRICES_CHANGED")
    eq(Stats.GetValue(Stats.GetTotal()), 800, "a later price changes nothing")
end)

test("a week-old price refreshed on another character is found at a login days later", function()
    use(auctionator_api(prices, ages))
    prices[FISH], ages[FISH] = 40, 7
    fish_cast({ { FISH, 2 } })
    wall = wall + 2 * DAY
    prices[FISH], ages[FISH] = 400, 1 -- refreshed yesterday, on another character
    ns.Fire("PRICES_CHANGED") -- the check a login runs
    eq(#open(), 0, "closed")
    eq(Stats.GetValue(Stats.GetTotal()), 800, "at the refreshed price")
end)

-- Review round 3: Auctionator was in use at the catch and had no price for the item. Whatever price it has later
-- came after the catch, at any hour of the check.
test("Auctionator in use without a price at the catch: any price it gets later is a newer one", function()
    use(auctionator_api(prices, ages))
    fish_cast({ { FISH, 2 } }) -- 22:00, say; recorded at the vendor price
    eq(open()[1].a, nil, "no age")
    eq(open()[1].p, 0, "Auctionator had no price for it")
    wall = wall + 12 * 3600 -- 10:00 the next day; another character scanned at 23:00: age 1
    prices[FISH], ages[FISH] = 300, 1
    eq(Prices.IsNewer(FISH, open()[1].t, nil, 0), true, "a price where there was none")
    ns.Fire("PRICES_CHANGED")
    eq(#open(), 0, "closed")
    eq(Stats.GetValue(Stats.GetTotal()), 600, "at Auctionator's price")
end)

-- Review rounds 2 and 5: a refreshed price can have, days later, the very age the old price would have by then
-- (whole days, the check before the catch's time of day, a refresh filed under the day before). Its changed price
-- tells.
test("a refresh the age cannot show is found by the changed price, whatever the hour of the check", function()
    use(auctionator_api(prices, ages))
    prices[FISH], ages[FISH] = 40, 2
    fish_cast({ { FISH, 2 } }) -- Monday 20:00, say
    eq(open()[1].a, 2, "the age at the catch")
    eq(open()[1].p, 40, "Auctionator's price at the catch")
    wall = wall + 38 * 3600 -- Wednesday 10:00; refreshed on Monday night by another character, filed under Sunday
    prices[FISH], ages[FISH] = 400, 3
    eq(Prices.IsNewer(FISH, open()[1].t, 2, 40), true, "the price changed: a newer one")
    eq(Prices.IsNewer(FISH, open()[1].t, 2, 400), false, "the same price at that age could be the old one")
    ns.Fire("PRICES_CHANGED")
    eq(#open(), 0, "closed")
    eq(Stats.GetValue(Stats.GetTotal()), 800, "at the refreshed price")
end)

-- Review rounds 1 and 2: the age kept with a group belongs to the time of its catch. When an unknown item's data
-- comes days later the group keeps it; an age read then would look like a newer price by itself.
test("an unknown item whose data comes days later still waits for a price newer than its catch", function()
    local HIDDEN = 19808
    use(auctionator_api(prices, ages))
    item_info_missing[HIDDEN] = true
    prices[HIDDEN], ages[HIDDEN] = 40, 1
    fish_cast({ { HIDDEN, 1 } })
    eq(open()[1].u, true, "open as an unknown item")
    wall = wall + 2 * DAY
    ages[HIDDEN] = 3 -- the same price, two days older
    item_info_missing[HIDDEN] = nil
    item_prices[HIDDEN] = 5
    fire("GET_ITEM_INFO_RECEIVED", HIDDEN, true)
    eq(#open(), 1, "no fresh price: it stays open")
    eq(open()[1].a, 1, "the age of the price at the catch")
    ns.Fire("PRICES_CHANGED")
    eq(#open(), 1, "the old price is not a newer one")
    eq(Stats.GetValue(Stats.GetTotal()), 40, "at the recorded value")
    prices[HIDDEN], ages[HIDDEN] = 400, 0
    ns.Fire("PRICES_CHANGED")
    eq(#open(), 0, "closed by the refreshed price")
    eq(Stats.GetValue(Stats.GetTotal()), 400, "at the fresh price")
end)

-- Review round 5: the age function is not one of the two the addon needs, so its failure must not switch
-- Auctionator's prices off. It then counts as missing: logged once, and a price counts as fresh.
test("a failing age call is logged once; Auctionator's prices stay in use and count as fresh", function()
    use(auctionator_api(prices, ages))
    prices[FISH], ages[FISH] = 100, 7
    Auctionator.API.v1.GetAuctionAgeByItemID = function()
        error("its API changed")
    end
    eq(Prices.IsFresh(FISH), true, "as without the age function")
    local errors = take_errors()
    eq(#errors, 1, "logged once")
    assert(tostring(errors[1]):find("its API changed", 1, true), tostring(errors[1]))
    eq(Prices.AuctionatorStatus(), "ready", "its prices stay in use")
    eq(Prices.Get(FISH), 100, "the price lookup works as before")
    eq(Prices.IsNewer(FISH, wall - 3600, 7, 100), false, "the same price is no newer one: open catches wait")
    eq(Prices.IsNewer(FISH, wall - 3600, 7, 90), true, "a changed price is")
    local age, price = Prices.Age(FISH)
    eq(age, nil, "no age")
    eq(price, 100, "the price is still handed on")
    eq(#take_errors(), 0, "no further error and no further call")
    fish_cast({ { FISH, 1 } })
    eq(#open(), 0, "a catch is closed at once")
end)

test("no auction request was sent by any of this", function()
    eq(#auction_requests, 0, "no request")
    eq(#auction_queries, 0, "no search query")
end)
