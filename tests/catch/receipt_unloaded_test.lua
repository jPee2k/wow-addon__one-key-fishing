-- Receipt.lua (spec 035, review round 1): an open catch is never re-priced while the client has not loaded its
-- item's data this session. Without the data the vendor price reads 0, so a fresh auction price below the vendor
-- price would be written down for good.

local AWAY, STALE = 6522, 6303
local DAY = 86400
local wall = 1800000000
time = function() return wall end

item_prices[AWAY], item_prices[STALE] = 50, 50
item_info_missing[AWAY], item_info_missing[STALE] = true, true -- not loaded yet in this session
player_map_id = 1415

local caught = wall - 2 * DAY
local function saved_bucket()
    return { casts = 2, catches = 2, misses = 0, modeTime = 60, castTime = 30, items = { [AWAY] = 2, [STALE] = 1 },
        worth = 150, worthItems = { [AWAY] = 100, [STALE] = 50 }, talentWorth = 0 }
end
login_with({
    priceRule = 2,
    -- a fresh price below the vendor price, learned on another character
    prices = { [AWAY] = { price = 30, quantity = 10, lots = 5, time = wall - 3600 } },
}, {
    stats = { total = saved_bucket(), zones = { ["1415:"] = saved_bucket() } },
    receipt = { snapshot = "none", missing = {}, open = {
        { i = AWAY, z = "1415:", d = math.floor(caught / DAY), s = caught - 600, n = 2, v = 100, tn = 0, tv = 0,
            t = caught },
        { i = STALE, z = "1415:", d = math.floor((caught - 6 * DAY) / DAY), s = caught - 600, n = 1, v = 50, tn = 0,
            tv = 0, t = caught - 6 * DAY }, -- caught 8 days ago
    } },
}, true, false)

local Stats = ns.Stats

local function open()
    return ns.charDB.receipt.open
end

local function asked(itemID)
    local count = 0
    for _, id in ipairs(item_load_requests) do
        count = count + (id == itemID and 1 or 0)
    end
    return count
end

test("a group whose item is not loaded waits for the data: no price is taken without the vendor price", function()
    advance(2) -- the receipt's check after the login
    eq(#open(), 1, "the group of the unloaded item still waits")
    eq(open()[1].i, AWAY, "it is the fresh one")
    eq(Stats.GetValue(Stats.GetTotal()), 150, "nothing was re-priced")
    eq(asked(AWAY), 1, "its data was asked for")
end)

test("a group past its 7 days is closed as recorded, loaded or not", function()
    eq(Stats.GetItemValue(Stats.GetTotal(), STALE), 50, "the recorded value")
    eq(asked(STALE), 0, "no data is needed to close it")
end)

test("a further check does not ask for the data again", function()
    ns.Fire("PRICES_CHANGED")
    ns.Fire("PRICES_CHANGED")
    eq(asked(AWAY), 1, "asked once in the session")
    eq(#open(), 1, "still waiting")
end)

test("when the data comes the group is re-priced with the vendor price known", function()
    item_info_missing[AWAY] = nil
    fire("GET_ITEM_INFO_RECEIVED", AWAY, true)
    eq(#open(), 0, "closed")
    eq(Stats.GetItemValue(Stats.GetTotal(), AWAY), 100, "the vendor price 50 beats the auction price 30")
    eq(Stats.GetValue(Stats.GetZones()["1415:"]), 150, "the zone")
end)
