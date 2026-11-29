-- A received record keeps its talent part l through the store and a relay (spec 028 FR-013, research P17); a client
-- before 028 rebuilds a cell from its own field list, drops l and keeps the clean base, and the record still passes.

local FISH, TROUT = 6291, 8365
OneKeyFishingDB = { shareNotice = true }
load_addon()

local Store = ns.Share.Store
local shared = ns.db.shared

local function cell()
    local out = catch_cell(10, 4, { [FISH] = { 10, 10 } })
    out.l = {
        ["1"] = { c = 8, i = { [TROUT] = { 2, 2 }, [FISH] = { 0, 1 } }, extra = 7 },
        ["2"] = { c = 2, i = { [TROUT] = { 1, 1 } } },
    }
    return out
end

local function received()
    return prove({ id = "llllllll", epoch = 0, seq = 1, builds = { ["1.60.1"] = { ["1415:3:47"] = cell() } } })
end

test("a stored record keeps l in fresh tables, without foreign fields", function()
    local record = received()
    eq(Store.Accept(shared, record), "new", "stored")
    local stored = shared.records["llllllll@0"].builds["1.60.1"]["1415:3:47"]
    assert(stored.l, "l kept")
    eq(stored.l["1"].c, 8, "rank 1 catches")
    eq(stored.l["1"].i[TROUT][1], 2, "an extra catch")
    eq(stored.l["1"].i[FISH][2], 1, "a merge's piece")
    eq(stored.l["2"].c, 2, "rank 2")
    eq(stored.l["1"].extra, nil, "a foreign field is dropped")
    local sent = record.builds["1.60.1"]["1415:3:47"]
    sent.l["1"].c = 99
    sent.l["1"].i[TROUT][1] = 99
    eq(stored.l["1"].c, 8, "the sender's table is not the stored one")
    eq(stored.l["1"].i[TROUT][1], 2, "nor its items")
end)

test("the record offered on holds l under its string keys", function()
    local stored = shared.records["llllllll@0"]
    local decoded = ns.Share.Decode(ns.Share.Encode(Store.ForSending(stored)))
    local l = decoded.builds["1.60.1"]["1415:3:47"].l
    eq(l["1"].c, 8, "rank 1")
    eq(l[1], nil, "no number key")
end)

-- 1.7.2's CleanCell (Exchange/Share.lua of release 1.7.2), its field list copied: c, m, t, px, py, i, p, a, q.
local function CleanItems172(items)
    local out = {}
    for itemID, entry in pairs(items or {}) do
        out[itemID] = { entry[1], entry[2] }
    end
    return out
end

local function CleanCell172(source)
    local out = { c = source.c, m = source.m, t = source.t, px = source.px, py = source.py,
        i = CleanItems172(source.i) }
    if source.p then
        out.p = { c = source.p.c, i = CleanItems172(source.p.i) }
    end
    if source.a then
        out.a = {}
        for areaID, count in pairs(source.a) do
            out.a[areaID] = count
        end
    end
    if source.q then
        out.q = {}
        for key, part in pairs(source.q) do
            out.q[key] = { c = part.c, m = part.m, i = CleanItems172(part.i) }
        end
    end
    return out
end

test("a 1.7.2 client drops l and keeps the base, and the record still passes", function()
    local source = cell()
    source.q = { ["2"] = { c = 3, m = 1, i = { [FISH] = { 3, 3 } } } }
    local old = CleanCell172(source)
    eq(old.l, nil, "l dropped")
    eq(old.c, 10, "catches")
    eq(old.i[FISH][2], 10, "the base pieces")
    eq(old.q["2"].c, 3, "the camp part")
    local record = prove({ id = "mmmmmmmm", epoch = 0, seq = 1, builds = { ["1.60.1"] = { ["1415:3:47"] = old } } })
    eq((ns.CatchDB.CheckRecord(record)), true, "the stripped record")
end)

test("the cleaned copy keeps only the ranks' keys of l", function()
    local raw = cell()
    raw.l["0"] = { c = 3, i = {} }
    raw.l.x = { c = 1, i = {} }
    raw.l[1] = { c = 5, i = {} }
    local clean = ns.Share.private.CleanCell(raw)
    eq(clean.l["1"].c, 8, "rank 1 kept")
    eq(clean.l["2"].c, 2, "rank 2 kept")
    eq(clean.l["0"], nil, "no rank 0")
    eq(clean.l.x, nil, "no other text key")
    eq(clean.l[1], nil, "no number key")
end)
