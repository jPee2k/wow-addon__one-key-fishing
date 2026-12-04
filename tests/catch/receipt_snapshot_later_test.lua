-- Receipt.lua (spec 035, final review): the old catches of an item whose data did not come at the first login keep
-- waiting across logins. At a later login an item the client has cached by then is valued at once; one still unknown
-- is asked for and valued when its data comes.

local CACHED, LATE, FISH = 30001, 30002, 6291
local wall = 1800000000
time = function() return wall end

item_prices[CACHED], item_prices[LATE], item_prices[FISH] = 50, 70, 10
item_info_missing[LATE] = true
player_map_id = 1415

-- The snapshot was done at an earlier login; the two items had no data then and kept their old pieces apart.
local function bucket()
    return { casts = 10, catches = 8, misses = 2, modeTime = 300, castTime = 100,
        items = { [FISH] = 4, [CACHED] = 2, [LATE] = 3 }, worth = 40, worthItems = { [FISH] = 40 }, talentWorth = 0,
        talentItems = { [CACHED] = 1 }, unpriced = { [CACHED] = 2, [LATE] = 3 }, unpricedTalent = { [CACHED] = 1 } }
end
login_with({ priceRule = 2 }, {
    stats = { total = bucket(), zones = { ["1415:"] = bucket() } },
    receipt = { snapshot = wall - 86400, open = {}, missing = { CACHED, LATE } },
}, true, false)

local Stats = ns.Stats

local function asked(itemID)
    local count = 0
    for _, id in ipairs(item_load_requests) do
        count = count + (id == itemID and 1 or 0)
    end
    return count
end

test("before the receipt's start the waiting items read at today's prices", function()
    eq(Stats.GetValue(Stats.GetTotal()), 40 + 2 * 50, "the recorded Fish and the waiting pieces (no data: 0)")
    eq(Stats.GetTalentValue(Stats.GetTotal()), 50, "the waiting talent piece")
end)

test("at the start an item the client has cached is valued at once; one still unknown is asked for", function()
    advance(2)
    local total = Stats.GetTotal()
    eq(total.worthItems[CACHED], 100, "the cached item, valued")
    eq(total.talentWorth, 50, "its talent piece")
    eq(total.unpriced[CACHED], nil, "no longer apart")
    eq(total.unpricedTalent, nil, "no talent piece left apart")
    eq(total.unpriced[LATE], 3, "the unknown one still waits")
    eq(ns.charDB.receipt.missing[1], LATE, "it is the one listed")
    eq(#ns.charDB.receipt.missing, 1, "only it")
    eq(asked(LATE), 1, "its data was asked for")
    eq(asked(CACHED), 0, "no request for a cached item")
    eq(Stats.GetValue(Stats.GetZones()["1415:"]), 40 + 100, "the zone")
end)

test("the late item's data comes: valued, the list is empty, the tables are gone", function()
    item_info_missing[LATE] = nil
    fire("ITEM_DATA_LOAD_RESULT", LATE, true)
    local total = Stats.GetTotal()
    eq(total.worthItems[LATE], 210, "valued")
    eq(total.unpriced, nil, "no old pieces left")
    eq(#ns.charDB.receipt.missing, 0, "nothing waits")
    eq(Stats.GetValue(total), 40 + 100 + 210, "the total")
    local lines = table.concat(Stats.DescribeReceipt(), "\n")
    assert(not lines:find("waiting for item data", 1, true), lines)
end)
