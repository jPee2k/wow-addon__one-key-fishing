-- Receipt.lua (spec 035, User Story 1): a catch records what it was worth at the moment it was caught, in the
-- session, the zone and the total and per item; no later price moves it.

local FISH, EEL, NOTHING = 6291, 6303, 7974
local wall = 1800000000
time = function() return wall end

item_prices[FISH], item_prices[EEL] = 10, 30
player_map_id = 1415
load_addon()
advance(3) -- the receipt's start after the login: a character without catches has nothing to value

local Stats, Prices = ns.Stats, ns.Prices

local function buckets()
    return { session = Stats.GetSession(), zone = Stats.GetCurrentZone(), total = Stats.GetTotal() }
end

-- A reliable own auction price, `age` seconds old.
local function scanned(itemID, price, age)
    ns.db.prices[itemID] = { price = price, quantity = 10, lots = 5, time = wall - (age or 0) }
end

test("a table without the fields reads 0 (an older bucket)", function()
    local old = { casts = 3, catches = 2, misses = 1, modeTime = 10, castTime = 5, items = { [FISH] = 4 } }
    eq(Stats.GetValue(old), 0, "the value")
    eq(Stats.GetTalentValue(old), 0, "the talent's value")
    eq(Stats.GetItemValue(old, FISH), 0, "an item's value")
end)

test("a catch adds its pieces times the price to the three buckets and to the item", function()
    fish_cast({ { FISH, 2 } })
    for name, bucket in pairs(buckets()) do
        eq(bucket.worth, 20, name .. " worth")
        eq(bucket.worthItems[FISH], 20, name .. " the item's worth")
        eq(Stats.GetValue(bucket), 20, name .. " GetValue")
        eq(Stats.GetItemValue(bucket, FISH), 20, name .. " GetItemValue")
        eq(Stats.GetItemValue(bucket, EEL), 0, name .. " an item not caught")
    end
end)

test("a later vendor price moves nothing; the next catch adds at the new price", function()
    with({ { item_prices, FISH, 50 } }, function()
        for name, bucket in pairs(buckets()) do
            eq(Stats.GetValue(bucket), 20, name .. " unchanged")
        end
        fish_cast({ { FISH, 1 } })
        for name, bucket in pairs(buckets()) do
            eq(Stats.GetValue(bucket), 70, name .. " one more piece at 50")
        end
    end)
    eq(Stats.GetValue(Stats.GetTotal()), 70, "and back at the old vendor price nothing moves either")
end)

test("a fresh reliable auction price above the vendor price is recorded, and no later price changes it", function()
    Stats.ResetAll()
    scanned(EEL, 400, 3600)
    fish_cast({ { EEL, 3 } })
    eq(Stats.GetValue(Stats.GetTotal()), 1200, "three pieces at the auction price")
    eq(#ns.charDB.receipt.open, 0, "a fresh price: the catch is closed")
    scanned(EEL, 900, 0)
    ns.Fire("PRICES_CHANGED")
    eq(Stats.GetValue(Stats.GetTotal()), 1200, "a newer price")
    ns.db.prices[EEL] = nil
    ns.Fire("PRICES_CHANGED")
    eq(Stats.GetValue(Stats.GetTotal()), 1200, "the price gone")
    Prices.SetAuctionPrices(false)
    eq(Stats.GetValue(Stats.GetTotal()), 1200, "auction prices off")
    Prices.SetAuctionPrices(true)
    eq(Stats.GetValue(Stats.GetTotal()), 1200, "and on again")
    eq(Stats.GetItemValue(Stats.GetSession(), EEL), 1200, "the session's item value too")
end)

test("an own price on few lots is not used: the vendor price is recorded", function()
    Stats.ResetAll()
    ns.db.prices[EEL] = { price = 400, quantity = 2, lots = 1, time = wall }
    fish_cast({ { EEL, 1 } })
    eq(Stats.GetValue(Stats.GetTotal()), 30, "the vendor price")
end)

test("the items of a bucket add up to its value", function()
    Stats.ResetAll()
    scanned(EEL, 400, 60)
    fish_cast({ { FISH, 2 }, { EEL, 1 } })
    fish_cast({ { FISH, 5 } })
    fish_cast({ { EEL, 2 } })
    for name, bucket in pairs(buckets()) do
        local sum = 0
        for _, value in pairs(bucket.worthItems) do
            sum = sum + value
        end
        eq(sum, bucket.worth, name .. " the sum of the items")
        eq(bucket.worth, 7 * 10 + 3 * 400, name .. " worth")
    end
end)

test("an item without any price adds 0", function()
    Stats.ResetAll()
    fish_cast({ { NOTHING, 4 } })
    eq(Stats.GetValue(Stats.GetTotal()), 0, "no value")
    eq(Stats.GetTotal().items[NOTHING], 4, "the pieces are counted as ever")
end)

test("another zone has its own sums", function()
    Stats.ResetAll()
    fish_cast({ { FISH, 1 } })
    local first = Stats.GetCurrentZone()
    with({ { _G, "sub_zone", "Crystal Lake" } }, function()
        fire("ZONE_CHANGED")
        fish_cast({ { FISH, 3 } })
        local second = Stats.GetCurrentZone()
        assert(second ~= first, "a second zone bucket")
        eq(Stats.GetValue(second), 30, "the second zone")
        eq(Stats.GetValue(first), 10, "the first zone")
        eq(Stats.GetValue(Stats.GetTotal()), 40, "the total")
        eq(Stats.GetValue(Stats.GetSession()), 40, "the session")
    end)
    fire("ZONE_CHANGED")
end)

test("Gold per hour's input is the recorded value, whatever the prices are now", function()
    Stats.ResetAll()
    fish_cast({ { FISH, 6 } })
    with({ { item_prices, FISH, 1000 } }, function()
        eq(Stats.GetValue(Stats.GetSession()), 60, "the session's recorded value")
    end)
end)
