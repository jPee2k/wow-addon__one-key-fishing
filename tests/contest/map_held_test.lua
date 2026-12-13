-- Contest/Map.lua (spec 025, research R17): the held records' contest points are added to the seed's squares,
-- weighted among the added players (p grows by them); an absorbed unit is not added; the own record is; with sharing
-- off only the imported records; a change of the map's data rebuilds and fires CONTEST_CHANGED("map").

local TASTY = 19807
local A, B, C = "aaaaaaaa", "baaaaaab", "caaaaaac"
local SQUARE = 37 * 50 + 15 -- x 0.3, y 0.75

OneKeyFishingDB = { shareNotice = true, settings = { shareDB = true } }
load_addon(function()
    ns.SeedData.absorbed = { [C] = { [1] = 50 } }
    ns.SeedData.contest = { map = 1434, grid = 50, squares = { [SQUARE] = { t = 10, p = 2 } } }
end)
local Contest = ns.Contest
local Store = ns.Share.Store
local shared = ns.db.shared
local changed = 0
ns.On("CONTEST_CHANGED", function(what) if what == "map" then changed = changed + 1 end end)

-- A cell of `tasty` Tastyfish and `other` other catches at x 0.3, y 0.75.
local function point(tasty, other)
    local n = tasty + other
    local cell = catch_cell(n, 0, { [TASTY] = { tasty, tasty }, [6291] = other > 0 and { other, other } or nil })
    cell.px, cell.py = 300 * n, 750 * n
    return cell
end

local function rec(id, seq, cell)
    local cells = { ["1434:3:37"] = cell }
    seq = math.max(seq, math.ceil(cell.t / ns.CatchDB.private.STEP_SECONDS))
    return prove({ id = id, epoch = 1, seq = seq, builds = { ["1.60.1"] = cells } }, nil, 4096)
end

local function square()
    return Contest.Squares()[SQUARE]
end

test("the seed's square alone", function()
    eq(square().t, 10, "t")
    eq(square().p, 2, "p")
end)

test("a held record adds its points; p grows; a mostly other cell adds nothing", function()
    Store.Accept(shared, rec(A, 3, point(6, 2)), 100)
    Store.Accept(shared, rec(B, 3, point(2, 6)), 100) -- under half Tastyfish
    Store.Accept(shared, rec(C, 3, point(9, 0)), 100) -- absorbed by the seed
    ns.Fire("SHARED_DATA_CHANGED")
    advance(1)
    eq(square().t, 16, "A's 6 added")
    eq(square().p, 3, "one player more")
end)

test("the own record's points are added", function()
    local own = ns.CatchDB.OwnRecord()
    own.builds["1.60.1"] = own.builds["1.60.1"] or {}
    own.builds["1.60.1"]["1434:3:37"] = point(4, 0)
    ns.Fire("SHARED_DATA_CHANGED")
    advance(1)
    eq(square().t, 20, "4 more")
    eq(square().p, 4, "the own player")
end)

test("sharing off: only the imported records are added", function()
    ns.Share.SetEnabled(false)
    advance(1)
    eq(square().t, 14, "A left out")
    shared.imported[A .. "@1"] = true
    ns.Fire("SHARED_DATA_CHANGED", { A .. "@1" }, shared)
    advance(1)
    eq(square().t, 20, "A imported")
    ns.Share.SetEnabled(true)
    advance(1)
end)

test("a change of the map's data rebuilds and fires CONTEST_CHANGED(map)", function()
    local before = changed
    Store.Accept(shared, rec("daaaaaad", 3, point(5, 0)), 100)
    ns.Fire("SHARED_DATA_CHANGED", { "daaaaaad@1" }, shared)
    advance(1)
    eq(changed, before + 1, "fired once")
    -- Five players with the seed's two: A's 6 and D's 5 capped against the seed's 10 and the own 4 (views' rule).
    eq(("%.3f"):format(square().t), "23.333", "the new points in, capped")
end)

test("a newer epoch of a player the seed holds adds points but no player (views' rule; review 2026-12-11)", function()
    local before = square()
    local t, p = before.t, before.p
    local cell = point(4, 0)
    local record = prove({ id = C, epoch = 2, seq = math.max(3, math.ceil(cell.t / ns.CatchDB.private.STEP_SECONDS)),
        builds = { ["1.60.1"] = { ["1434:3:37"] = cell } } }, nil, 4096)
    Store.Accept(shared, record, 100)
    ns.Fire("SHARED_DATA_CHANGED", { C .. "@2" }, shared)
    advance(1)
    eq(square().t > t, true, "its points in")
    eq(square().p, p, "already among the seed's players")
end)

test("the own catch is never capped, as in the views; others are, from five players on (review 2026-12-11)", function()
    local own = ns.CatchDB.OwnRecord()
    own.builds["1.60.1"]["1434:3:37"] = point(100, 0)
    ns.Fire("SHARED_DATA_CHANGED")
    advance(1)
    eq(square().p, 5, "five players")
    eq(square().t, 10 + 100 + 6 + 5 + 4, "the own 100 whole; the others under the cap")
end)
