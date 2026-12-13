-- Contest/Map.lua (spec 025, research R17, R19): the seed's contest squares, the best square, the bands and paleness;
-- an empty or missing table gives no squares and no error.

load_addon(function()
    ns.SeedData.contest = { map = 1434, grid = 50, squares = {
        [207] = { t = 40, p = 4 }, [307] = { t = 80, p = 3 }, [358] = { t = 17, p = 1 },
        [9999] = "bad", [410] = { t = 0, p = 1 },
    } }
end)
local Contest = ns.Contest

test("the seed's squares and the best one", function()
    local squares, best, grid = Contest.Squares()
    eq(grid, 50, "grid")
    eq(best, 80, "best")
    eq(squares[207].t, 40, "a square")
    eq(squares[358].p, 1, "its players")
    eq(squares[9999], nil, "a bad entry left out")
    eq(squares[410], nil, "t = 0 left out")
end)

test("the bands against the best square", function()
    eq(Contest.Band(60, 80), "green", "0.75")
    eq(Contest.Band(40, 80), "yellow", "0.5")
    eq(Contest.Band(20, 80), "orange", "0.25")
    eq(Contest.Band(19, 80), "red", "below")
    eq(Contest.Band(5, 0), "red", "no best")
end)

test("an empty or missing table: no squares, no error", function()
    ns.SeedData.contest = { map = 1434, grid = 50, squares = {} }
    ns.Fire("SHARED_DATA_CHANGED")
    advance(1)
    local squares, best = Contest.Squares()
    eq(next(squares), nil, "empty")
    eq(best, 0, "no best")
    ns.SeedData.contest = nil
    ns.Fire("SHARED_DATA_CHANGED")
    advance(1)
    eq(next((Contest.Squares())), nil, "missing")
    ns.SeedData.contest = { map = 1435, grid = 50, squares = { [1] = { t = 3, p = 1 } } }
    ns.Fire("SHARED_DATA_CHANGED")
    advance(1)
    eq(next((Contest.Squares())), nil, "another map's table")
end)
