-- Catch/Receipt.lua (specs/044-performance, research R9): the data of an item nobody waits for walks no list; the set
-- of the awaited items follows the open groups and the items the snapshot misses.

local OPEN, MISSING, NEW, OTHER = 6522, 6303, 6308, 6291
local DAY = 86400
local wall = 1800000000
time = function() return wall end
item_prices[OPEN], item_prices[MISSING], item_prices[NEW] = 50, 50, 5
item_info_missing[OPEN], item_info_missing[MISSING], item_info_missing[NEW] = true, true, true
player_map_id, player_map_position, fishing_rank = 1415, { 0.43, 0.78 }, 230

local caught = wall - 2 * DAY
login_with({ priceRule = 2, settings = { auctionPrices = true } }, {
    stats = { total = { casts = 3, catches = 3, misses = 0, modeTime = 60, castTime = 30,
        items = { [OPEN] = 2, [MISSING] = 1 }, worth = 0, worthItems = {}, talentWorth = 0,
        unpriced = { [MISSING] = 1 } }, zones = {} },
    receipt = { snapshot = caught, missing = { MISSING }, open = { { i = OPEN, z = "1415:",
        d = math.floor(caught / DAY), s = caught - 600, n = 2, v = 0, tn = 0, tv = 0, t = caught, u = true } } },
}, true, false)
advance(5)

local walks = 0

-- Both lists behind a proxy that counts the walks over them, until `fn` returns.
local function Counted(fn)
    local receipt = ns.charDB.receipt
    local lists = { missing = receipt.missing, open = receipt.open }
    for name, list in pairs(lists) do
        receipt[name] = setmetatable({}, { __index = function(_, key)
            walks = walks + 1
            return list[key]
        end, __len = function() return #list end })
    end
    walks = 0
    fn()
    for name, list in pairs(lists) do
        receipt[name] = list
    end
    return walks
end

local function Data(itemID)
    fire("GET_ITEM_INFO_RECEIVED", itemID, true)
    fire("ITEM_DATA_LOAD_RESULT", itemID, true)
end

local function Value(itemID)
    return ns.Stats.GetItemValue(ns.Stats.GetTotal(), itemID)
end

test("an item nobody waits for walks no list", function()
    Data(OTHER) -- the set is made
    eq(Counted(function()
        Data(OTHER)
        Data(4306)
    end), 0)
end)

test("the data of a missed item values it and of an open group's item closes or keeps the group", function()
    eq(#ns.charDB.receipt.missing, 1)
    item_info_missing[MISSING] = nil
    Data(MISSING)
    eq(#ns.charDB.receipt.missing, 0)
    eq(Value(MISSING), 50)
    item_info_missing[OPEN] = nil
    Data(OPEN)
    eq(Value(OPEN), 100, "the vendor price")
    eq(ns.charDB.receipt.open[1].u, nil, "valued")
    eq(Counted(function() Data(MISSING) end), 0, "no more awaited")
end)

test("a new catch is awaited, and after Reset all nothing is", function()
    fish_cast({ { NEW, 1 } })
    eq(Value(NEW), 0)
    item_info_missing[NEW] = nil
    Data(NEW)
    eq(Value(NEW), 5)
    ns.Stats.ResetAll()
    eq(#ns.charDB.receipt.open, 0)
    Data(NEW)
    eq(Counted(function() Data(NEW) end), 0)
end)
