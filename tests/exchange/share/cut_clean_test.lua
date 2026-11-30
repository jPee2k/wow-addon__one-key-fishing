-- The cut counts in the exchange (specs/032-honest-misses FR-013, FR-014, research R6): a stored record keeps u and a
-- part's u; a client of 1.8.0 drops them and keeps the totals, and its copy still passes the check under the same
-- seq; an import string carries u.

local FISH = 6291
OneKeyFishingDB = { shareNotice = true, settings = { shareDB = true } }
player_map_id = 1415
player_map_position = { 0.43, 0.78 }
fishing_rank = 230
load_addon()

local Share, Store, P = ns.Share, ns.Share.Store, ns.Share.private
local shared = ns.db.shared

local function cell()
    local made = catch_cell(10, 6, { [FISH] = { 10, 10 } })
    made.u = 4
    made.q = { ["1"] = { c = 2, m = 3, u = 2, i = { [FISH] = { 2, 2 } } } }
    return made
end

local function record(id)
    return prove({ id = id, epoch = 0, seq = 2, builds = { ["1.60.1"] = { ["1415:3:47"] = cell() } } })
end

-- 1.8.0's CleanCell (Exchange/Share.lua of release 1.8.0), its field list copied: no u anywhere.
local function CleanCell180(source)
    local items = function(list)
        local out = {}
        for itemID, entry in pairs(list or {}) do
            out[itemID] = { entry[1], entry[2] }
        end
        return out
    end
    local out = { c = source.c, m = source.m, t = source.t, px = source.px, py = source.py, i = items(source.i) }
    if source.q then
        out.q = {}
        for key, part in pairs(source.q) do
            out.q[key] = { c = part.c, m = part.m, i = items(part.i) }
        end
    end
    return out
end

test("a stored record keeps u and the part's u", function()
    eq(Store.Accept(shared, record("uuuuuuuu")), "new", "stored")
    local stored = shared.records["uuuuuuuu@0"].builds["1.60.1"]["1415:3:47"]
    eq(stored.u, 4, "the cell's cut casts")
    eq(stored.q["1"].u, 2, "the part's cut casts")
    eq(P.CleanCell(catch_cell(1, 1, { [FISH] = { 1, 1 } })).u, nil, "a cell without u gets none")
end)

test("1.8.0 drops u, keeps the totals, and its copy passes the check under the same seq", function()
    local old = CleanCell180(cell())
    eq(old.u, nil, "u dropped")
    eq(old.q["1"].u, nil, "the part's u dropped")
    eq(old.m, 6, "misses kept")
    local copy = prove({ id = "uuuuuuuu", epoch = 0, seq = 2, builds = { ["1.60.1"] = { ["1415:3:47"] = old } } })
    local ok, reason = ns.CatchDB.CheckRecord(copy)
    eq(ok, true, tostring(reason))
end)

test("an export string of a record with u imports it with u", function()
    local text = P.ExportText({ Share.Encode(Store.ForSending(record("vvvvvvvv"))) })
    Share.Import(text)
    for _ = 1, 5000 do
        if Share.TransferState().state == "idle" then
            break
        end
        advance(0)
    end
    local imported = assert(shared.records["vvvvvvvv@0"], "imported")
    eq(imported.builds["1.60.1"]["1415:3:47"].u, 4, "the cell's cut casts")
    eq(imported.builds["1.60.1"]["1415:3:47"].q["1"].u, 2, "the part's cut casts")
end)
