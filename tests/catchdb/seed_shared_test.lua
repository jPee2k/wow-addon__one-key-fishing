-- The bundled seed's equal { catches, pieces } entries are one table (specs/044-performance, contracts/seed-layout.md):
-- no view, list or record writes into a table of the seed, and the numbers are those of a seed without shared tables.

local TASTY = 19807
local ITEMS = { 6291, 6303, 6304, 6308, 6355, 6358, 6359, 6361, 6362, TASTY }
for i, itemID in ipairs(ITEMS) do
    item_names[itemID], item_prices[itemID] = "Item " .. i, 10 * i
end
player_level, player_map_id, player_map_position, fishing_rank = 60, 1434, { 0.43, 0.78 }, 300
for mapID = 1434, 1437 do
    map_parents[mapID] = 1415
end
map_types[1415] = 2

-- A fresh seed; `entry(catches, pieces)` makes an item entry.
local function Seed(entry)
    local cells = {}
    for mapID = 1434, 1437 do
        for n = 1, 6 do
            local items = {}
            for i, itemID in ipairs(ITEMS) do
                items[itemID] = entry(8 + (i * n) % 5, 12 + (i * n) % 5)
            end
            cells[("%d:%d:%02d"):format(mapID, n % 4, 40 + n)] = { c = 80, m = 9, u = 3, t = 900, k = 2, px = 80 * 4300,
                py = 80 * 7800, a = { [35] = 40 }, i = items,
                q = { ["1"] = { c = 20, m = 1, k = 1, i = { [ITEMS[n]] = entry(8, 12) } } },
                p = { c = 10, m = 1, i = { [ITEMS[n]] = entry(8, 12) } },
                l = { ["1"] = { c = 12, i = { [ITEMS[n]] = entry(8, 12) } } } }
        end
    end
    return { epoch = 1, built = "", build = "1.60.1", absorbed = {}, resets = {}, cells = cells,
        contest = { map = 1434, grid = 50, squares = { [1865] = { t = 6, p = 2 }, [1866] = { t = 3, p = 1 } } } }
end

local function Shared()
    local entries = {}
    return Seed(function(catches, pieces)
        local key = catches .. "," .. pieces
        entries[key] = entries[key] or { catches, pieces }
        return entries[key]
    end)
end

local FILTERS = {}
for _, change in ipairs({ {}, { range = 1 }, { source = "mine" }, { water = "pool" }, { water = "open" },
    { bonus = "none" }, { bonus = "bonusOnly" }, { talent = 1 } }) do
    local filter = { range = "all", source = "all", water = "all", bonus = "all" }
    for field, value in pairs(change) do
        filter[field] = value
    end
    table.insert(FILTERS, filter)
end

-- Everything that reads the seed; returns the catalog's numbers as text.
local function ReadAll()
    local CatchDB, Catalog, BestPlaces = ns.CatchDB, ns.Catalog, ns.BestPlaces
    for _, filter in ipairs(FILTERS) do
        for _, mapID in ipairs(CatchDB.Maps(filter)) do
            CatchDB.QueryMap(mapID, filter)
            CatchDB.QueryCells(mapID, filter)
            CatchDB.Query(mapID, "41", filter)
        end
    end
    for mapID = 1434, 1437 do
        CatchDB.PoolPlaces(mapID)
        CatchDB.EachCountedRecord(mapID, function() end)
    end
    CatchDB.ScanItems()
    BestPlaces.Zones(FILTERS[1])
    Catalog.Items(FILTERS[1])
    advance(5) -- the jobs of both
    BestPlaces.Zones(FILTERS[1])
    BestPlaces.Spots(1434, FILTERS[1])
    ns.Contest.Squares()
    ns.Contest.Places()
    local out = {}
    for _, itemID in ipairs(ITEMS) do
        for _, place in ipairs(Catalog.Places(itemID, FILTERS[1])) do
            table.insert(out, ("%d:%d:%.6f:%d:%d:%d"):format(itemID, place.mapID, place.chance, place.catches,
                place.itemCatches, place.players))
        end
        Catalog.Spots(itemID, 1434, FILTERS[1])
        Catalog.SpotGroups(itemID, 1434, FILTERS[1])
        Catalog.TooltipLines(itemID)
    end
    return table.concat(out, " ")
end

-- A login on `seed`, every reader, then a catch on a seed place and another player's record there, and again.
local function Play(seed)
    forget_addon()
    OneKeyFishingDB, OneKeyFishingCharDB = nil, nil
    load_addon(function() ns.SeedData = seed end)
    ns.db.settings.contestHelper = true
    local before = ReadAll()
    fish_cast({ { ITEMS[1], 2 }, { ITEMS[2], 1 } })
    eq(ns.Share.Store.Accept(ns.db.shared, prove({ id = "kkkkkkkk", epoch = 0, seq = 9, builds = { ["1.60.1"] = {
        ["1434:1:41"] = catch_cell(9, 0, { [ITEMS[1]] = { 9, 9 } }) } } })), "new")
    advance(5)
    return before, ReadAll()
end

test("nothing writes into the seed, before and after a catch and another player's record on its places", function()
    local seed = Shared()
    local before, after = Play(seed)
    assert(before ~= after, "the catch and the record count")
    same(seed, Shared())
end)

test("ten items have the numbers of a seed with separate entries", function()
    local before, after = Play(Shared())
    local plainBefore, plainAfter = Play(Seed(function(catches, pieces) return { catches, pieces } end))
    assert(#before > 500, "the items have places")
    eq(before, plainBefore)
    eq(after, plainAfter)
end)
