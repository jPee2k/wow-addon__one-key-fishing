-- Catalog/BestCatches.lua: the Best catches orders (specs/036-stats-window FR-003 to FR-008, research R3): Quality,
-- Price per piece and the ties on buckets of known counts and recorded values; no junk; then the player's own
-- catches: a Luremaster extra is a piece, the value is the one recorded at the catch, the Session bucket after a
-- reset, and List sends nothing. The tests run in order and share one login.

local BLUE, FISH, CHEAP_FISH, GOLD, JUNK = 91001, 91002, 91003, 91004, 91005
local QUEST, CLAM, UNKNOWN = 16967, 5523, 91006 -- GameData.FishedQuestItems, GameData.FishedContainers
local ALPHA, BRAVO, ALPHA2 = 91011, 91012, 91013
local REDGILL, TROUT = 13758, 8365

item_qualities[BLUE] = 3
item_qualities[JUNK] = 0
unknown_items[UNKNOWN] = true -- the client does not know it yet: no quality, no name
item_names[ALPHA], item_names[BRAVO], item_names[ALPHA2] = "Alpha", "Bravo", "Alpha"
item_names[FISH], item_names[CHEAP_FISH] = "Fish", "Cheap Fish"

player_map_id = 1415
fishing_rank = 300
item_prices[REDGILL], item_prices[TROUT] = 10, 30
load_addon()

local BestCatches, Stats = ns.BestCatches, ns.Stats

-- A bucket of known counts and recorded values ({ [itemID] = { count, copper } }), as the statistics keep it.
local function bucket(items)
    local out = { items = {}, worthItems = {} }
    for itemID, entry in pairs(items) do
        out.items[itemID], out.worthItems[itemID] = entry[1], entry[2]
    end
    return out
end

local function ids(rows)
    local out = {}
    for _, row in ipairs(rows) do
        table.insert(out, row.itemID)
    end
    return table.concat(out, " ")
end

local function rowOf(rows, itemID)
    for _, row in ipairs(rows) do
        if row.itemID == itemID then
            return row
        end
    end
end

test("Quality: a blue caught once above a common fish caught 600 times; in a quality the price per piece", function()
    local b = bucket({ [BLUE] = { 1, 10 }, [FISH] = { 600, 3000 }, [CHEAP_FISH] = { 2, 4 }, [UNKNOWN] = { 1, 900 } })
    local rows, state = BestCatches.List(b, "quality")
    eq(state, "ready", "no catalog under Quality")
    eq(ids(rows), table.concat({ BLUE, FISH, CHEAP_FISH, UNKNOWN }, " "),
        "blue first; Fish (5c a piece) before Cheap Fish (2c); the unknown quality last whatever its price")
    eq(rowOf(rows, FISH).count, 600, "the count")
    eq(rowOf(rows, FISH).value, 3000, "the recorded value")
    eq(rowOf(rows, FISH).perPiece, 5, "the price per piece")
    eq(rowOf(rows, BLUE).quality, 3, "the quality")
    eq(rowOf(rows, UNKNOWN).quality, nil, "not known yet")
end)

test("Price: a 5 g item caught once above a 2 c fish caught 1000 times, by its price per piece", function()
    local b = bucket({ [GOLD] = { 1, 50000 }, [CHEAP_FISH] = { 1000, 2000 }, [BLUE] = { 4, 400 } })
    local rows = BestCatches.List(b, "price")
    eq(ids(rows), table.concat({ GOLD, BLUE, CHEAP_FISH }, " "), "5 g, then 1 s, then 2 c a piece")
    eq(rows[1].perPiece, 50000, "the piece's price, not a sum")
    eq(rowOf(rows, CHEAP_FISH).value, 2000, "the fish's sum is larger than the gold item's")
end)

test("no junk in any order and any bucket; quest items and containers stay", function()
    local b = bucket({ [JUNK] = { 50, 500 }, [QUEST] = { 1, 0 }, [CLAM] = { 3, 30 }, [FISH] = { 1, 5 } })
    for _, order in ipairs(BestCatches.ORDERS) do
        local rows = BestCatches.List(b, order)
        eq(rowOf(rows, JUNK), nil, order .. ": no junk")
        assert(rowOf(rows, QUEST) and rowOf(rows, CLAM), order .. ": the quest item and the clam are listed")
    end
    eq(#BestCatches.List(bucket({ [JUNK] = { 1, 1 } }), "quality"), 0, "a bucket of junk only gives no rows")
end)

test("ties: by name, then by item ID; an empty bucket gives no rows", function()
    local b = bucket({ [BRAVO] = { 1, 10 }, [ALPHA2] = { 2, 20 }, [ALPHA] = { 3, 30 } })
    eq(ids(BestCatches.List(b, "quality")), table.concat({ ALPHA, ALPHA2, BRAVO }, " "), "Quality")
    eq(ids(BestCatches.List(b, "price")), table.concat({ ALPHA, ALPHA2, BRAVO }, " "), "Price")
    eq(#BestCatches.List(bucket({}), "quality"), 0, "no rows")
    eq(#BestCatches.List({ items = {} }, "price"), 0, "no rows without recorded values either")
end)

test("an unknown order reads as Quality", function()
    local b = bucket({ [BLUE] = { 1, 10 }, [GOLD] = { 1, 50000 } })
    eq(ids(BestCatches.List(b, "count")), ids(BestCatches.List(b, "quality")), "the Quality order")
end)

test("a Luremaster extra is a piece of the item: an item caught only as an extra is an ordinary row", function()
    ns.IsFishingPoleEquipped = function() return true end
    traits = { configs = { [1187] = 4711 }, nodes = { [110293] = { activeRank = 1 } } }
    fire("TRAIT_CONFIG_LIST_UPDATED")
    temp_enchant = { enchantID = 265 }
    fish_cast({ { REDGILL, 1 }, { TROUT, 1 } }, nil, nil, { 1, 1 }) -- the Trout of the later slot is the extra
    temp_enchant = nil
    local total = Stats.GetTotal()
    eq(total.talentItems[TROUT], 1, "the Trout is the talent's")
    local row = assert(rowOf(BestCatches.List(total, "quality"), TROUT), "the Trout's row")
    eq(row.count, total.items[TROUT], "counted as the bucket counts it")
    eq(row.value, Stats.GetItemValue(total, TROUT), "its recorded value")
end)

test("the value is the one recorded at the catch: a later price change does not move it", function()
    fish_cast({ { REDGILL, 2 } })
    local total = Stats.GetTotal()
    local before = rowOf(BestCatches.List(total, "price"), REDGILL)
    item_prices[REDGILL] = 5000
    ns.Fire("PRICES_CHANGED")
    local after = rowOf(BestCatches.List(total, "price"), REDGILL)
    eq(after.value, before.value, "the recorded value")
    eq(after.value, Stats.GetItemValue(total, REDGILL), "Stats.GetItemValue")
    eq(after.perPiece, after.value / after.count, "the price per piece")
    item_prices[REDGILL] = 10
end)

test("the Session bucket after a reset gives no rows; All time keeps them", function()
    assert(#BestCatches.List(Stats.GetSession(), "quality") > 0, "the session has the catches")
    Stats.ResetSession()
    eq(#BestCatches.List(Stats.GetSession(), "quality"), 0, "an empty session")
    assert(#BestCatches.List(Stats.GetTotal(), "quality") > 0, "the total keeps them")
end)

test("List sends no auction request and fires no message", function()
    local fired, fire = 0, ns.Fire
    ns.Fire = function(...)
        fired = fired + 1
        return fire(...)
    end
    local requests = #auction_requests
    for _, order in ipairs({ "quality", "price" }) do
        BestCatches.List(Stats.GetTotal(), order)
    end
    ns.Fire = fire
    eq(fired, 0, "no message")
    eq(#auction_requests, requests, "no auction request")
end)
