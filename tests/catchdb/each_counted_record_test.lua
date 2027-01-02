-- CatchDB/Views.lua EachCountedRecord and CappedSum (spec 025, research R17): per player, the cells the views count on
-- one map: other players' records with sharing on, only the imported ones with it off, never a unit the seed absorbed,
-- and the own record; CappedSum caps a player at a fifth from five players on. The tests share one login.

local TASTY = 19807
local A, B, C = "aaaaaaaa", "baaaaaab", "caaaaaac"

OneKeyFishingDB = { shareNotice = true, settings = { shareDB = true } }
load_addon(function()
    ns.SeedData.absorbed = { [C] = { [1] = 50 } }
end)

local Store = ns.Share.Store
local shared = ns.db.shared

local function rec(id, epoch, seq, key)
    local cells = { [key] = catch_cell(4, 1, { [TASTY] = { 4, 4 } }) }
    seq = math.max(seq, math.ceil(cells[key].t / ns.CatchDB.private.STEP_SECONDS))
    return prove({ id = id, epoch = epoch, seq = seq, builds = { ["1.60.1"] = cells } }, nil, 4096)
end

local function walk(mapID)
    local seen = {}
    ns.CatchDB.EachCountedRecord(mapID, function(cells, id) seen[id] = #cells end)
    return seen
end

eq(Store.Accept(shared, rec(A, 1, 3, "1434:3:37"), 100), "new", "A on 1434")
eq(Store.Accept(shared, rec(B, 1, 3, "1415:3:47"), 100), "new", "B elsewhere")
Store.Accept(shared, rec(C, 1, 3, "1434:3:37"), 100) -- absorbed by the seed

test("another player's cells on the map, not elsewhere, not absorbed", function()
    local seen = walk(1434)
    eq(seen[A], 1, "A's cell")
    eq(seen[B], nil, "B is on another map")
    eq(seen[C], nil, "C is in the seed")
end)

test("the own record counts", function()
    local own = ns.CatchDB.OwnRecord()
    own.builds["1.60.1"] = own.builds["1.60.1"] or {}
    own.builds["1.60.1"]["1434:3:38"] = catch_cell(2, 0, { [TASTY] = { 2, 2 } })
    ns.Fire("SHARED_DATA_CHANGED") -- written past Settle
    eq(walk(1434)[own.id], 1, "the own cell")
end)

test("sharing off: only the imported records", function()
    ns.Share.SetEnabled(false)
    eq(walk(1434)[A], nil, "A not imported")
    shared.imported[A .. "@1"] = true
    ns.Fire("SHARED_DATA_CHANGED", { A .. "@1" }, shared)
    eq(walk(1434)[A], 1, "A imported")
    ns.Share.SetEnabled(true)
end)

test("CappedSum: no cap below five players, a fifth from five on", function()
    eq(ns.CatchDB.CappedSum({ a = 100, b = 10 }), 110, "two players: no cap")
    eq(ns.CatchDB.CappedSum({ a = 1000, b = 10, c = 10, d = 10, e = 10 }), 50,
        "five: the long session capped at the rest's level")
end)

test("own marks the character's ID only; CappedSum counts the base and all players (review 2026-12-11)", function()
    local owns = {}
    ns.CatchDB.EachCountedRecord(1434, function(_, id, _, own) owns[id] = own end)
    eq(owns[ns.CatchDB.OwnRecord().id], true, "the own ID")
    eq(owns[A], false, "another player")
    eq(ns.CatchDB.CappedSum({ b = 10, c = 10 }), 20, "two players: no cap")
    eq(ns.CatchDB.CappedSum({ b = 1000, c = 10 }, 100, 5), 0.2 * (100 + 10) / 0.8 + 10,
        "five players with the seed's: b at the cap the base and the rest allow")
end)
