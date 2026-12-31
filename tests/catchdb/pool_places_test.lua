-- CatchDB/Views.lua (specs/044-performance, FR-013, FR-027): what a map's reader reads again: PoolPlaces only its own
-- map's cells, the reporters of a map once per stamp, the list of the maps once per stamp version and source.

local FISH = 6291
player_map_id, player_map_position, fishing_rank = 1415, { 0.43, 0.78 }, 230

local function pool(c, poolCatches)
    local cell = catch_cell(c, 0, { [FISH] = { c, c } })
    cell.p = { c = poolCatches, m = 0, i = { [FISH] = { poolCatches, poolCatches } } }
    return cell
end

local read = {} -- the seed places read since the last reset
OneKeyFishingDB = { shareNotice = true, settings = { shareDB = true } }
load_addon(function()
    local cells = {}
    for _, mapID in ipairs({ 1415, 1416, 1417 }) do
        cells[mapID .. ":3:47"] = pool(20, 3)
        cells[mapID .. ":0:12"] = pool(20, 5)
        cells[mapID .. ":1:55"] = pool(20, 0)
        cells[mapID .. ":2:x"] = catch_cell(4, 0, { [FISH] = { 4, 4 } })
    end
    -- An empty table over the cells: each read of a place is seen.
    local proxy = setmetatable({}, {
        __index = function(_, key)
            read[key] = true
            return cells[key]
        end,
        __pairs = function()
            return function(_, key)
                local place, cell = next(cells, key)
                return place, cell
            end
        end,
    })
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = proxy }
end)
advance(0)

local CatchDB = ns.CatchDB
local shared = ns.db.shared
local ALL = { range = "all", source = "all", water = "all" }

local function Accept(id, places)
    local cells = {}
    for place, cell in pairs(places) do
        cells[place] = cell
    end
    eq(ns.Share.Store.Accept(shared, prove({ id = id, epoch = 0, seq = 1, builds = { ["1.60.1"] = cells } })), "new")
end

local function Digits(set)
    local list = {}
    for digits in pairs(set) do
        table.insert(list, digits)
    end
    table.sort(list)
    return table.concat(list, ",")
end

test("PoolPlaces gives the places of the seed, the own records and the others', its map only", function()
    Accept("aaaaaaaa", { ["1415:2:33"] = pool(5, 2), ["1416:2:34"] = pool(5, 2) })
    local own = CatchDB.OwnRecord()
    own.builds["1.60.1"] = { ["1415:1:21"] = pool(5, 1), ["1417:1:22"] = pool(5, 1) }
    ns.Fire("SHARED_DATA_CHANGED")
    CatchDB.QueryMap(1417, ALL) -- the indexes are made
    read = {}
    eq(Digits(CatchDB.PoolPlaces(1415)), "12,21,33,47")
    for place in pairs(read) do
        assert(place:find("^1415:"), "a cell of another map: " .. place)
    end
    eq(ns.CountKeys(read), 4)
    read = {}
    CatchDB.PoolPlaces(1415)
    eq(next(read), nil, "kept until the stamp moves")
    eq(Digits(CatchDB.PoolPlaces(1416)), "12,34,47")
    eq(Digits(CatchDB.PoolPlaces(9999)), "")
end)

test("the reporters of a map are counted once per stamp, whatever the filter or the spot", function()
    local walks = 0
    local others = CatchDB.private.others.byPrefix
    local prefix = "1415:2"
    local entries = others[prefix]
    others[prefix] = setmetatable({}, { __pairs = function()
        walks = walks + 1
        return next, entries, nil
    end })
    CatchDB.QueryMap(1415, ALL)
    local first = walks
    CatchDB.QueryMap(1415, { range = 0, source = "all", water = "all" })
    CatchDB.Query(1415, "47", { range = 0, source = "all", water = "all" })
    eq(walks, first, "range 0 sums nothing of range 2, and the reporters are known")
    others[prefix] = entries
end)

test("the maps are listed once per source while no stamp moved", function()
    local all = CatchDB.Maps(ALL)
    eq(table.concat(all, ","), "1415,1416,1417")
    assert(CatchDB.Maps({ range = 2, source = "all", water = "pool" }) == all, "two filters of one source")
    local mine = CatchDB.Maps({ range = "all", source = "mine" })
    eq(#mine, 0)
    assert(CatchDB.Maps({ range = 1, source = "mine" }) == mine)
    player_map_id = 3001
    fish_cast({ { FISH, 1 } })
    eq(table.concat(CatchDB.Maps(ALL), ","), "1415,1416,1417,3001", "a catch on a new map")
    eq(table.concat(CatchDB.Maps({ range = "all", source = "mine" }), ","), "3001")
end)
