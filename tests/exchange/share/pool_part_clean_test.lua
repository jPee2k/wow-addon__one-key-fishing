-- The pool part's misses in the exchange (spec 040, research R16): a stored record keeps p.m and p.u; a client before
-- 040 drops them and keeps the totals, and its copy still passes the check.

local FISH = 6291
OneKeyFishingDB = { shareNotice = true, settings = { shareDB = true } }
player_map_id = 1415
player_map_position = { 0.43, 0.78 }
fishing_rank = 230
load_addon()

local Store, P = ns.Share.Store, ns.Share.private
local shared = ns.db.shared

local function cell()
    local made = catch_cell(10, 6, { [FISH] = { 10, 10 } })
    made.u = 2
    made.p = { c = 4, m = 3, u = 1, i = { [FISH] = { 4, 4 } } }
    return made
end

-- 1.10.1's CleanCell of the pool part (Exchange/Share.lua of release 1.10.1): c and i only.
local function CleanCell1101(source)
    local out = P.CleanCell(source)
    out.p = { c = source.p.c, i = out.p.i }
    return out
end

test("a stored record keeps the pool part's misses and cut casts", function()
    eq(Store.Accept(shared, prove({ id = "pppppppp", epoch = 0, seq = 2,
        builds = { ["1.60.1"] = { ["1415:3:47"] = cell() } } })), "new", "stored")
    local stored = shared.records["pppppppp@0"].builds["1.60.1"]["1415:3:47"]
    eq(stored.p.m, 3, "misses")
    eq(stored.p.u, 1, "cut casts")
    eq(P.CleanCell(catch_cell(1, 1, { [FISH] = { 1, 1 } })).p, nil, "a cell without a part gets none")
end)

test("an older client's copy drops them and still passes", function()
    local old = CleanCell1101(cell())
    eq(old.p.m, nil)
    local ok, reason = ns.CatchDB.CheckRecord(prove({ id = "qqqqqqqq", epoch = 0, seq = 2,
        builds = { ["1.60.1"] = { ["1415:3:47"] = old } } }))
    eq(ok, true, reason)
end)
