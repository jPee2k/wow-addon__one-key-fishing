-- What the views and the catalog keep is bounded (specs/044-performance, research R13 and R16), and what they answer is
-- what a client without the bounds answers. The tests share one login, in order.

local FISH, TROUT, CLAM = 6291, 6303, 5523
item_names[FISH], item_names[TROUT], item_names[CLAM] = "Fish", "Trout", "Clam"
item_prices[FISH], item_prices[TROUT] = 10, 100
player_level, fishing_rank = 60, 300

local MAPS = 25
load_addon(function()
    local cells = {}
    for n = 1, MAPS do
        map_names[3000 + n] = "Zone " .. n
        for cell = 41, 43 do
            cells[("%d:3:%d"):format(3000 + n, cell)] = { c = 60, m = 5, t = 700, k = 2, px = 60 * 4300, py = 60 * 7800,
                i = { [FISH] = { 40 + n, 50 }, [TROUT] = { cell - 40, 3 }, [CLAM] = cell == 41 and { 20, 20 } or nil },
                q = cell == 41 and { ["1"] = { c = 55, m = 0, k = 2, i = { [CLAM] = { 20, 20 } } } } or nil }
        end
    end
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = cells }
end)

local Catalog, CatchDB, BestPlaces = ns.Catalog, ns.CatchDB, ns.BestPlaces
local FILTER = Catalog.DefaultFilter()

local function Filter(range, water)
    return { range = range, source = "all", water = water or "all", bonus = "all" }
end

-- A deep copy without the tables' identities.
local function Copy(value)
    if type(value) ~= "table" then
        return value
    end
    local out = {}
    for key, field in pairs(value) do
        out[key] = Copy(field)
    end
    return out
end

test("the views of the five filters used last are kept; a sixth drops the one used longest ago", function()
    local filters = { Filter(0), Filter(1), Filter(2), Filter(3), Filter("all"), Filter("all", "open") }
    local views, first = {}, nil
    for i = 1, 5 do
        views[i] = CatchDB.QueryMap(3001, filters[i])
    end
    for i = 1, 5 do
        eq(CatchDB.QueryMap(3001, filters[i]), views[i], "kept: " .. i)
    end
    first = Copy(views[2])
    CatchDB.QueryMap(3001, filters[1]) -- used again: the second is now the oldest
    CatchDB.QueryMap(3001, filters[6])
    for _, i in ipairs({ 1, 3, 4, 5 }) do
        eq(CatchDB.QueryMap(3001, filters[i]), views[i], "still kept: " .. i)
    end
    local again = CatchDB.QueryMap(3001, filters[2])
    assert(again ~= views[2], "dropped")
    same(Copy(again), first, "built again with equal numbers")
    eq(CatchDB.QueryCells(3001, filters[2]), CatchDB.QueryCells(3001, filters[2]), "every kind of view of a filter")
end)

test("two views share no table, and a later one leaves an earlier one as it was", function()
    local one = CatchDB.QueryMap(3002, Filter("all"))
    local before = Copy(one)
    local seen = {}
    local function Walk(value, fn)
        if type(value) == "table" then
            fn(value)
            for _, field in pairs(value) do
                Walk(field, fn)
            end
        end
    end
    Walk(one, function(value) seen[value] = true end)
    local two = CatchDB.QueryMap(3003, Filter("all"))
    Walk(two, function(value) assert(not seen[value], "a shared table") end)
    CatchDB.QueryCells(3004, Filter("all"))
    same(Copy(one), before)
    eq(one.catches, 180)
    eq(two.items[1].itemID, FISH)
    eq(two.items[1].catches, 129)
    near(two.items[1].chance, 129 / 180)
end)

test("a place of the index has at most eight fields and answers as before, a tagged item with its bonus's numbers",
    function()
    Catalog.Items(FILTER)
    advance(5)
    local count, fields, sort = 0, 0, table.sort
    with({ { table, "sort", function(list, before)
        if type(list[1]) == "table" and list[1].view and list[1].order then
            for _, place in ipairs(list) do
                count, fields = count + 1, math.max(fields, ns.CountKeys(place))
            end
        end
        return sort(list, before)
    end } }, function()
        player_map_id, player_map_position = 3001, { 0.43, 0.78 }
        fish_cast({ { FISH, 1 }, { TROUT, 1 } })
        advance(5)
        Catalog.Items(FILTER)
        advance(5) -- the first catch of an item moves every map: the job renews them
    end)
    assert(count >= MAPS, "the places were sorted")
    assert(fields <= 8, fields .. " fields")
    local places = Catalog.Places(CLAM, FILTER)
    eq(#places, MAPS)
    eq(places[1].bonus ~= nil and not places[1].bonus.plain, true, "a camp bonus's item")
    eq(places[1].catches, places[1].bonus.catches)
    eq(places[1].players, places[1].bonus.players)
    near(places[1].chance, places[1].bonus.chance)
    eq(places[1].itemCatches, 20)
end)

test("the spot lists: sorted as the places, kept while nothing changes, 20 at most", function()
    local rows = Catalog.Spots(TROUT, 3005, FILTER)
    eq(rows[1].cell .. " " .. rows[2].cell .. " " .. rows[3].cell, "43 42 41", "the highest chance first")
    eq(Catalog.Spots(TROUT, 3005, FILTER), rows, "kept")
    eq(#Catalog.SpotGroups(TROUT, 3005, FILTER), 3, "no subzone known: the spots themselves")
    local before = Copy(rows)
    for n = 6, 24 do
        Catalog.Spots(TROUT, 3000 + n, FILTER)
    end
    eq(Catalog.Spots(TROUT, 3005, FILTER), rows, "20 lists: still kept")
    Catalog.Spots(TROUT, 3025, FILTER)
    local again = Catalog.Spots(TROUT, 3005, FILTER)
    assert(again ~= rows, "the 21st emptied the table")
    same(Copy(again), before)
    fish_cast({ { FISH, 1 } })
    advance(5)
    Catalog.Items(FILTER)
    assert(Catalog.Spots(TROUT, 3005, FILTER) ~= again, "emptied with the item lists")
end)

test("the ranking keeps a zone's top items, not its item table; the zones and spots answer as before", function()
    BestPlaces.SetSafe(false)
    BestPlaces.Zones(FILTER)
    advance(5)
    local zones = BestPlaces.Zones(FILTER)
    eq(#zones, 10)
    eq(zones[1].items, nil)
    eq(zones[1].top[1].itemID, FISH)
    assert(zones[1].goldPerHour > zones[10].goldPerHour)
    local spots = BestPlaces.Spots(zones[1].mapID, FILTER)
    assert(#spots > 0 and spots[1].top[1], "the spots keep their top items")
end)
