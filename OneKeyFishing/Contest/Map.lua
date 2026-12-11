-- Contest/Map: the contest map (spec 025, research R17, R19): the squares of map 1434 (a grid of 50 x 50) with the
-- weighted Speckled Tastyfish of the contest points in them: the seed's table (npm run harvest), plus the points of
-- the records the views count that the seed does not hold, weighted among their own players. Built on first use and
-- again when the map's data changes (CatchDB.MapStamp); the walk reads only map 1434's cells (CatchDB's index).
local _, ns = ...

local Contest = ns.Contest
local X = ns.GameData.Extravaganza

local GRID = 50 -- the contest map's squares per side (the seed's own grid, tools/harvest.mjs, must match)
local BANDS = { { "green", 0.75 }, { "yellow", 0.5 }, { "orange", 0.25 } }

-- The square index (row * GRID + col) and the Tastyfish of a cell, or nil when it is no contest point: Tastyfish at
-- least half its catches, at the player's own point (px, py: the casts' points summed, in thousandths). The same rule
-- as tools/harvest.mjs contestPoint.
local function Point(cell)
    local items = type(cell.i) == "table" and cell.i or nil
    local entry = items and items[X.TASTYFISH]
    local tasty = type(entry) == "table" and tonumber(entry[1]) or 0
    local c, m = tonumber(cell.c) or 0, tonumber(cell.m) or 0
    local px, py, n = tonumber(cell.px), tonumber(cell.py), c + m
    if tasty <= 0 or tasty * 2 < c or not px or not py or n <= 0 then
        return nil
    end
    local x, y = px / n / 1000, py / n / 1000
    if not (x >= 0 and x <= 1 and y >= 0 and y <= 1) then
        return nil
    end
    local col = math.min(GRID - 1, math.floor(x * GRID))
    local row = math.min(GRID - 1, math.floor(y * GRID))
    return row * GRID + col, tasty
end

-- The seed's squares: index -> { t, p }, copied (the run-time part is added to them).
local function SeedSquares()
    local squares = {}
    local seed = ns.SeedData and ns.SeedData.contest
    if type(seed) ~= "table" or seed.map ~= X.MAP or seed.grid ~= GRID or type(seed.squares) ~= "table" then
        return squares
    end
    for index, square in pairs(seed.squares) do
        local t, p = type(square) == "table" and tonumber(square.t), type(square) == "table" and tonumber(square.p)
        if type(index) == "number" and t and t > 0 and p and p >= 1 then
            squares[index] = { t = t, p = p }
        end
    end
    return squares
end

local squares, best = {}, 0
local builtStamp -- CatchDB.MapStamp(1434) of the last build, nil before the first

local function Build()
    squares, best = SeedSquares(), 0
    local added = {} -- index -> player ID -> Tastyfish
    local inSeed = {} -- the players of whom the seed holds an older epoch: already in its squares' p
    local ownID
    ns.CatchDB.EachCountedRecord(X.MAP, function(cells, id, seeded, own)
        inSeed[id] = seeded or nil
        ownID = own and id or ownID
        for _, cell in ipairs(cells) do
            local index, tasty = Point(cell)
            if index then
                added[index] = added[index] or {}
                added[index][id] = (added[index][id] or 0) + tasty
            end
        end
    end)
    for index, amounts in pairs(added) do
        local square = squares[index] or { t = 0, p = 0 }
        local known, mine = 0, ownID and amounts[ownID] or 0 -- the own catch is never capped, as in the views
        for id, value in pairs(amounts) do
            if inSeed[id] and value > 0 then
                known = known + 1 -- counted only above the seed's own p, as the views' Players does
            end
        end
        if ownID then
            amounts[ownID] = nil
        end
        local others = 0
        for _, value in pairs(amounts) do
            others = others + (value > 0 and 1 or 0)
        end
        local players = math.max(square.p, known) + others + (mine > 0 and 1 or 0) - known
        local t = ns.CatchDB.CappedSum(amounts, square.t + mine, players)
        if t + mine > 0 then
            square.t, square.p = square.t + mine + t, players
            squares[index] = square
        end
    end
    for _, square in pairs(squares) do
        best = math.max(best, square.t)
    end
    builtStamp = ns.CatchDB.MapStamp(X.MAP)
end

-- squares (index -> { t, p }), best (the largest t), the grid's size; empty without data.
function Contest.Squares()
    if ns.db and builtStamp ~= ns.CatchDB.MapStamp(X.MAP) then
        Build()
    end
    return squares, best, GRID
end

-- A square's band against the best one (research R19): green from 0.75, yellow from 0.5, orange from 0.25, red below.
function Contest.Band(t, top)
    local share = (top and top > 0) and (tonumber(t) or 0) / top or 0
    for _, band in ipairs(BANDS) do
        if share >= band[2] then
            return band[1]
        end
    end
    return "red"
end

-- The map's data changed (a catch settled, others' records came or went): rebuilt at once once it was built, and the
-- views hear CONTEST_CHANGED("map"). Checked a frame later, after CatchDB settled the change; a map never built waits
-- for its first use (no timer then).
local pending = false
local function Changed()
    if pending or not builtStamp then
        return
    end
    pending = true
    C_Timer.After(0, function()
        pending = false
        if builtStamp and ns.db and builtStamp ~= ns.CatchDB.MapStamp(X.MAP) then
            ns.Safe("Contest", Build)
            ns.Fire("CONTEST_CHANGED", "map")
        end
    end)
end
ns.On("FISH_CAUGHT", Changed)
ns.On("FISH_MISSED", Changed)
ns.On("SHARED_DATA_CHANGED", Changed)

-- The order of the bands in the window's list (research R16); a spot the map does not cover comes last.
local BAND_ORDER = { green = 1, yellow = 2, orange = 3, red = 4 }

-- A spot's Tastyfish (the squares inside its cell of the catalog's grid, CatchDB.GRID a side) and its best square's t.
local function CellSquares(cell, squares, grid)
    local cx, cy = ns.CatchDB.CellXY(cell)
    local tasty, top = 0, 0
    if not cx then
        return tasty, top
    end
    local per = grid / ns.CatchDB.GRID
    for row = cy * per, cy * per + per - 1 do
        for col = cx * per, cx * per + per - 1 do
            local square = squares[row * grid + col]
            if square then
                tasty, top = tasty + square.t, math.max(top, square.t)
            end
        end
    end
    return tasty, top
end

local function Before(a, b)
    local ra, rb = a.band and BAND_ORDER[a.band] or 5, b.band and BAND_ORDER[b.band] or 5
    if ra ~= rb then
        return ra < rb
    end
    if a.tasty ~= b.tasty then
        return a.tasty > b.tasty
    end
    return tostring(a.order) < tostring(b.order)
end

-- The window's "Where to fish" (research R16): the catalog's spots of Speckled Tastyfish on map 1434, grouped by
-- subzone, each with its Tastyfish on the contest map (tasty), the band of its best square, its pin; sorted by band,
-- then by tasty; spots without a square last (band nil).
function Contest.Places()
    local squares, best, grid = Contest.Squares()
    local rows = {}
    for _, spot in ipairs(ns.Catalog.Spots(X.TASTYFISH, X.MAP, ns.Catalog.DefaultFilter())) do
        local row = {}
        for key, value in pairs(spot) do
            row[key] = value -- a copy: the catalog keeps its rows
        end
        local top
        row.tasty, top = CellSquares(spot.cell, squares, grid)
        row.top = top
        row.band = top > 0 and Contest.Band(top, best) or nil
        table.insert(rows, row)
    end
    table.sort(rows, Before)
    return ns.Catalog.GroupSpots(rows, function(spots)
        local group = { tasty = 0, top = 0 }
        for _, spot in ipairs(spots) do
            group.tasty, group.top = group.tasty + spot.tasty, math.max(group.top, spot.top)
        end
        group.band = group.top > 0 and Contest.Band(group.top, best) or nil
        return group
    end, Before)
end
