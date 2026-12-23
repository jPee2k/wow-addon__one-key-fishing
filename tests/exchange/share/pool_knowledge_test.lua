-- The record's pool knowledge k in the exchange (spec 040, research R12, data-model "The record's knowledge k"): it
-- survives the store, the sending copy, the codec and the import and export; unknown object IDs are dropped, not
-- refused; a client before 040 drops k and keeps the record; every broken rule refuses the record.

local FISH = 6291
OneKeyFishingDB = { shareNotice = true, settings = { shareDB = true } }
player_map_id = 1415
player_map_position = { 0.43, 0.78 }
fishing_rank = 230
load_addon()

local Share, Store, P = ns.Share, ns.Share.Store, ns.Share.private
local shared = ns.db.shared

local function knowledge()
    return { n = { { l = "deDE", t = "Lachsschwarm", i = { 180656, 180663 }, v = 2 } },
        s = { { m = 1421, x = 5123, y = 4987, i = { 180656 }, v = 3 } } }
end

local function rec(id, k)
    return prove({ id = id, epoch = 0, seq = 2, k = k,
        builds = { ["1.60.1"] = { ["1415:3:47"] = catch_cell(4, 1, { [FISH] = { 4, 4 } }) } } })
end

local function settle()
    for _ = 1, 5000 do
        if Share.TransferState().state == "idle" then
            return
        end
        advance(0)
    end
    error("the transfer did not end")
end

test("k survives the store, the sending copy and the codec", function()
    eq(Store.Accept(shared, rec("kkkkkkkk", knowledge())), "new")
    local stored = shared.records["kkkkkkkk@0"]
    same(stored.k, knowledge(), "stored")
    local sent = Store.ForSending(stored)
    same(sent.k, knowledge(), "sent")
    same(Share.Decode(Share.Encode(sent)).k, knowledge(), "through the codec")
end)

test("unknown object IDs are dropped, an entry left with none too; the record is kept", function()
    local k = knowledge()
    k.n[1].i = { 999999, 180656 }
    table.insert(k.s, { m = 1421, x = 1, y = 2, i = { 999998 }, v = 1 })
    eq(ns.CatchDB.CheckRecord(rec("llllllll", k)), true, "accepted")
    eq(Store.Accept(shared, rec("llllllll", k)), "new")
    local stored = shared.records["llllllll@0"].k
    same(stored.n[1].i, { 180656 })
    eq(#stored.s, 1, "the point of an unknown kind is gone")
    eq(Share.CleanKnowledge({ n = {}, s = { { m = 1, x = 1, y = 1, i = { 999998 }, v = 1 } } }), nil, "nothing left")
end)

test("a client before 040 drops k and relays a record that still passes", function()
    local old = Store.ForSending(shared.records["kkkkkkkk@0"])
    old.k = nil
    eq(ns.CatchDB.CheckRecord(old), true)
end)

test("the export and the import keep k", function()
    assert(Share.Export(), "the export started")
    settle()
    local text = Share.TransferState().export.text
    shared.records["kkkkkkkk@0"] = nil
    shared.imported = {}
    ns.Fire("SHARED_DATA_CHANGED", { "kkkkkkkk@0" }, shared)
    Share.Import(text)
    settle()
    same(shared.records["kkkkkkkk@0"].k, knowledge())
end)

test("every broken rule refuses the record", function()
    local function broken(change)
        local k = knowledge()
        change(k)
        return (ns.CatchDB.CheckRecord(rec("mmmmmmmm", k)))
    end
    eq(broken(function(k) k.n[1].l = 1 end), false, "a locale not a string")
    eq(broken(function(k) k.n[1].t = 2 end), false, "a name not a string")
    eq(broken(function(k) k.n[1].i = {} end), false, "no IDs")
    eq(broken(function(k) k.n[1].i = { 1.5 } end), false, "a broken ID")
    eq(broken(function(k) k.n[1].v = 0 end), false, "no visits")
    eq(broken(function(k) k.s[1].m = 0 end), false, "map 0")
    eq(broken(function(k) k.s[1].x = 10001 end), false, "x beyond the map")
    eq(broken(function(k) k.s[1].y = -1 end), false, "y below the map")
    eq(broken(function(k) k.s[1].x = 1.5 end), false, "x not whole")
    eq(broken(function(k) k.n = { [2] = k.n[1] } end), false, "n not a list")
    eq((ns.CatchDB.CheckRecord(rec("mmmmmmmm", "k"))), false, "k not a table")
    eq((ns.CatchDB.CheckRecord(rec("mmmmmmmm", knowledge()))), true, "the unbroken one passes")
end)

test("what a later version may widen is cut, not refused: the record is kept", function()
    local k = knowledge()
    k.n[2] = { l = "xxXX", t = "Neu", i = { 180656 }, v = 1 } -- a locale this version does not know
    k.n[3] = { l = "deDE", t = string.rep("a", 65), i = { 180656 }, v = 1 } -- a longer name
    k.n[1].i = { 180184, 180248, 180369, 180582, 180655, 180656, 180657, 180658, 180661 } -- nine IDs
    k.n[1].v = 20000
    for i = 2, 201 do
        k.s[i] = k.s[1]
    end
    local record = rec("wwwwwwww", k)
    eq((ns.CatchDB.CheckRecord(record)), true, "not refused")
    eq(Store.Accept(shared, record), "new")
    local stored = shared.records["wwwwwwww@0"].k
    eq(#stored.n, 1, "the unknown locale and the long name dropped")
    eq(#stored.n[1].i, 8, "eight IDs kept")
    eq(stored.n[1].v, 10000, "the visits cut")
    eq(#stored.s, 200, "200 points kept")
end)

test("before a game restart after the update (no pool data loaded) k is dropped and the record kept", function()
    with({ { ns, "Pools", nil }, { ns.GameData, "Pools", nil } }, function()
        eq((ns.CatchDB.CheckRecord(rec("nnnnnnnn", knowledge()))), true, "not refused")
        eq(Store.Accept(shared, rec("nnnnnnnn", knowledge())), "new")
        eq(shared.records["nnnnnnnn@0"].k, nil, "k dropped")
    end)
end)

test("the own record goes without k when only k takes it over the size a peer takes", function()
    local record = rec("oooooooo", knowledge())
    local limit = P.MAX_RECORD_BYTES
    local function encode(outgoing)
        return outgoing.k and string.rep("x", limit + 1) or "fits"
    end
    eq((P.OwnSendable(record, encode, true)), "fits", "sent without k")
    eq((P.OwnSendable(record, function() return string.rep("x", limit + 1) end)), false, "too large without k too")
end)
