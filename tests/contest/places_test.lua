-- Contest/Map.lua Places (spec 025, research R16, SC-005): the catalog's spots of Speckled Tastyfish on map 1434, each
-- with the Tastyfish of the contest squares inside its cell and the band of its best square, grouped by subzone;
-- sorted by band, then by Tastyfish, so a place of many orange squares stays below one with a green square; spots the
-- contest map does not cover come last.

local TASTY = 19807
area_names[201], area_names[202] = "The Savage Coast", "Jaguero Isle"
waypoint_maps[1434] = true

-- A seed cell of `c` Tastyfish at cell (x, y) of the 10 x 10 grid, in subzone `area`.
local function cell(c, x, y, area)
    return { c = c, m = 0, t = c * 10, k = 2, px = (x + 0.5) * 100 * c, py = (y + 0.5) * 100 * c,
        a = area and { [area] = c } or nil, i = { [TASTY] = { c, c } } }
end

local function square(col, row)
    return row * 50 + col
end

load_addon(function()
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = {
        ["1434:2:13"] = cell(40, 1, 3, 201), -- A: one green square
        ["1434:2:14"] = cell(40, 1, 4, 201), -- B: three orange squares, more Tastyfish than A
        ["1434:2:23"] = cell(40, 2, 3, 202), -- C: one yellow square
        ["1434:2:24"] = cell(40, 2, 4, nil), -- D: no square
    }, contest = { map = 1434, grid = 50, squares = {
        [square(5, 15)] = { t = 80, p = 3 },
        [square(6, 20)] = { t = 30, p = 2 }, [square(6, 21)] = { t = 30, p = 2 }, [square(6, 22)] = { t = 30, p = 2 },
        [square(10, 15)] = { t = 45, p = 2 },
        [square(40, 40)] = { t = 70, p = 2 }, -- no spot there
    } } }
end)
local Contest = ns.Contest

test("grouped by subzone, sorted by band, then by Tastyfish; uncovered last", function()
    local list = Contest.Places()
    eq(#list, 3, "the Savage Coast's group, C, D")
    local group = list[1]
    eq(group.area, 201, "the group with the green square first")
    eq(group.band, "green", "its best square's band")
    eq(group.tasty, 80 + 90, "its squares summed")
    eq(group.spots[1].cell, "13", "A (green) before B")
    eq(group.spots[2].cell, "14", "B (orange, 90) below A (green, 80)")
    eq(group.spots[2].band, "orange", "B is orange")
    eq(group.pin ~= nil, true, "a pin")
    eq(list[2].cell, "23", "C")
    eq(list[2].band, "yellow", "yellow")
    eq(list[3].cell, "24", "D last")
    eq(list[3].band, nil, "not covered")
    eq(list[3].tasty, 0, "no Tastyfish on the contest map")
end)

test("the catalog's own rows are not changed", function()
    for _, spot in ipairs(ns.Catalog.Spots(TASTY, 1434, ns.Catalog.DefaultFilter())) do
        eq(spot.tasty, nil, "no tasty on the catalog's row " .. spot.cell)
    end
end)
