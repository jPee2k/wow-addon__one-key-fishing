-- Receipt.lua (spec 035, User Story 3): the catches made before the receipt have counts only. Once per character
-- they are valued at the prices of that day, when their items' data has come; until then they read at today's prices.
-- (The wait that runs out and the pace of the data requests: receipt_snapshot_wait_test.lua.)

local FISH, EEL, HIDDEN = 6291, 6303, 19808
local wall = 1800000000
time = function() return wall end

item_prices[FISH], item_prices[EEL] = 10, 30
item_info_missing[HIDDEN] = true -- the client has no data for it yet
player_map_id = 1415

local function old_bucket(items, talentItems)
    return { casts = 20, catches = 15, misses = 5, modeTime = 600, castTime = 300, items = items,
        talentItems = talentItems }
end
-- Statistics of 1.8.3: counts, no money, no receipt.
login_with({
    priceRule = 2,
    prices = { [EEL] = { price = 100, quantity = 10, lots = 5, time = wall - 60 } },
}, {
    stats = {
        total = old_bucket({ [FISH] = 10, [EEL] = 2, [HIDDEN] = 1 }, { [FISH] = 2 }),
        zones = {
            ["1415:"] = old_bucket({ [FISH] = 6, [EEL] = 2 }, { [FISH] = 2 }),
            ["1415:Crystal Lake"] = old_bucket({ [FISH] = 4, [HIDDEN] = 1 }),
        },
    },
}, true, false)

local Stats = ns.Stats

local function receipt()
    return ns.charDB.receipt
end

local function total()
    return Stats.GetTotal()
end

local function zone(key)
    return Stats.GetZones()[key]
end

test("at the login the old counts are set apart and the snapshot is pending", function()
    eq(receipt().snapshot, "pending", "pending")
    eq(total().unpriced[FISH], 10, "the total's old Fish")
    eq(total().unpriced[HIDDEN], 1, "the total's old hidden item")
    eq(total().unpricedTalent[FISH], 2, "the total's old talent pieces")
    eq(zone("1415:").unpriced[EEL], 2, "a zone's old Eel")
    eq(zone("1415:Crystal Lake").unpriced[FISH], 4, "the other zone's old Fish")
    eq(zone("1415:Crystal Lake").unpricedTalent, nil, "no talent pieces there: no table")
    eq(total().worth, nil, "nothing is recorded yet")
end)

test("while it is pending the old catches read at today's prices, as before the update", function()
    eq(Stats.GetValue(total()), 10 * 10 + 2 * 100, "the total: Fish at vendor, Eel at auction, the hidden item at 0")
    eq(Stats.GetTalentValue(total()), 2 * 10, "the talent's value")
    eq(Stats.GetItemValue(total(), EEL), 200, "an item's value")
    with({ { item_prices, FISH, 20 } }, function()
        eq(Stats.GetValue(total()), 10 * 20 + 2 * 100, "it follows today's price")
    end)
end)

test("a catch made while it is pending is recorded and does not enter the old pieces", function()
    fish_cast({ { FISH, 1 } })
    eq(total().worth, 10, "recorded")
    eq(total().unpriced[FISH], 10, "the old pieces are the old ones")
    eq(total().items[FISH], 11, "the count has every piece")
    eq(Stats.GetValue(total()), 10 * 10 + 2 * 100 + 10, "old at today's price plus the recorded catch")
end)

test("the run asks for the unknown item's data and waits for it", function()
    -- the run started 2 s after the first loading screen, during the cast above
    local asked = 0
    for _, itemID in ipairs(item_load_requests) do
        asked = asked + (itemID == HIDDEN and 1 or 0)
    end
    eq(asked, 1, "the hidden item's data was asked for once")
    eq(receipt().snapshot, "pending", "still pending without its data")
    advance(5)
    eq(receipt().snapshot, "pending", "and it keeps waiting")
end)

test("with every item known the old catches are valued once, at the prices of that moment", function()
    item_info_missing[HIDDEN] = nil
    item_prices[HIDDEN] = 500
    local version = Stats.GetVersion()
    wall = wall + 20
    advance(1) -- the run's next look
    eq(receipt().snapshot, wall, "done, stamped with the time")
    eq(#receipt().missing, 0, "nothing waits for its data")
    assert(Stats.GetVersion() > version, "the version moved")
    eq(total().worth, 10 * 10 + 2 * 100 + 500 + 10, "the total: the old pieces and the catch made meanwhile, once")
    eq(total().worthItems[FISH], 110, "its Fish")
    eq(total().worthItems[EEL], 200, "its Eel")
    eq(total().worthItems[HIDDEN], 500, "its hidden item")
    eq(total().talentWorth, 20, "the talent's old pieces")
    eq(zone("1415:").worth, 6 * 10 + 2 * 100 + 10, "the zone the character fished in meanwhile")
    eq(zone("1415:").talentWorth, 20, "its talent pieces")
    eq(zone("1415:Crystal Lake").worth, 4 * 10 + 500, "the other zone")
    for name, bucket in pairs({ total = total(), zone = zone("1415:"), lake = zone("1415:Crystal Lake") }) do
        eq(bucket.unpriced, nil, name .. ": no old pieces left")
        eq(bucket.unpricedTalent, nil, name .. ": no old talent pieces left")
        local sum = 0
        for _, value in pairs(bucket.worthItems) do
            sum = sum + value
        end
        eq(sum, bucket.worth, name .. ": the items add up")
        eq(Stats.GetValue(bucket), bucket.worth, name .. ": GetValue is the recorded value")
    end
end)

test("after the snapshot no price moves the old catches", function()
    local before = Stats.GetValue(total())
    with({ { item_prices, FISH, 9999 }, { item_prices, HIDDEN, 1 } }, function()
        ns.db.prices[EEL] = { price = 7, quantity = 10, lots = 5, time = wall }
        ns.Fire("PRICES_CHANGED")
        eq(Stats.GetValue(total()), before, "the total")
        eq(Stats.GetItemValue(total(), EEL), 200, "an item")
        eq(Stats.GetTalentValue(total()), 20, "the talent's value")
    end)
end)

test("a done snapshot is never run again", function()
    local stamp = receipt().snapshot
    wall = wall + 1000
    fire("PLAYER_LOGIN")
    advance(60)
    eq(receipt().snapshot, stamp, "the same stamp")
    eq(total().unpriced, nil, "no old pieces set apart again")
end)

test("the whole run sent no auction request", function()
    eq(#auction_requests, 0, "no request")
    eq(#auction_queries, 0, "no search query")
end)
