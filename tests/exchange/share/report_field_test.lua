-- The record's problem report r in the exchange (specs/041-author-reports research R6, data-model "Validation"):
-- Share.CleanReport keeps what fits the rules and cleans the texts again; the store, the sending copy, the codec and
-- the export keep it; no check refuses a record for it; a record over the limit goes without r first; with sharing
-- off the export carries no own unit's r.

local FISH = 6291
OneKeyFishingDB = { shareNotice = true, settings = { shareDB = true } }
player_map_id = 1415
player_map_position = { 0.43, 0.78 }
fishing_rank = 230
load_addon()

local Share, Store, P = ns.Share, ns.Share.Store, ns.Share.private
local shared = ns.db.shared

local function report()
    return { v = 1, a = "1.12.0", u = { 12345, 67890 },
        e = { { x = "FISH_CAUGHT", m = "Catch/Stats.lua:120: attempt to index a nil value (field 'cells')",
            s = { "Catch/Stats.lua:120", "Core/Core.lua:201" }, n = 3 } } }
end

local function rec(id, r)
    return prove({ id = id, epoch = 0, seq = 2, r = r,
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

-- The decoded own units of an export string.
local function exportedOwn()
    assert(Share.Export(), "the export started")
    settle()
    local body = Share.TransferState().export.text:match("^OKF:%d+:%d+:%w+:(.*):END$")
    local own = {}
    for item in body:gmatch("[^,]+") do
        local record = Share.Decode(item)
        if record.id == shared.myID then
            table.insert(own, record)
        end
    end
    return own
end

test("a good report comes back equal, in fresh tables", function()
    local r = report()
    local clean = Share.CleanReport(r)
    same(clean, report())
    assert(clean ~= r and clean.e ~= r.e and clean.e[1] ~= r.e[1] and clean.u ~= r.u, "fresh tables")
end)

test("not a table, a bad format or a bad version gives no report", function()
    eq(Share.CleanReport(nil), nil)
    eq(Share.CleanReport("x"), nil)
    for _, change in ipairs({
        function(r) r.v = 0 end, function(r) r.v = 1001 end, function(r) r.v = 1.5 end, function(r) r.v = "1" end,
        function(r) r.a = "" end, function(r) r.a = ("1"):rep(33) end, function(r) r.a = "1.2 beta" end,
        function(r) r.a = 12 end,
    }) do
        local r = report()
        change(r)
        eq(Share.CleanReport(r), nil)
    end
    eq(Share.CleanReport({ v = 1, a = "dev", u = { 5 } }).a, "dev", "dev is a version")
end)

test("bad items are dropped, the rest sorted, distinct and cut to 16", function()
    local r = report()
    r.u = { 0, -3, 2.5, 2147483648, "7", 30, 30, 20 }
    same(Share.CleanReport(r).u, { 20, 30 })
    r.u = {}
    for id = 40, 1, -1 do
        table.insert(r.u, id)
    end
    local kept = Share.CleanReport(r).u
    eq(#kept, 16)
    eq(kept[1], 1)
    eq(kept[16], 16)
    r.u, r.e = { "x" }, nil
    eq(Share.CleanReport(r), nil, "neither u nor e left")
end)

test("entries are cut to 10 and to 2,048 bytes from the end; a bad entry is dropped", function()
    local r = report()
    r.e = {}
    for i = 1, 12 do
        table.insert(r.e, { x = "C" .. i, m = "message " .. i, s = {}, n = 1 })
    end
    local e = Share.CleanReport(r).e
    eq(#e, 10)
    eq(e[1].x, "C1", "the order is kept: newest first")
    r.e = {}
    local lines = { "Catch/Stats.lua:1", "Catch/Stats.lua:2", "Catch/Stats.lua:3", "Catch/Stats.lua:4" }
    for i = 1, 10 do
        table.insert(r.e, { x = "C" .. i, m = ("m"):rep(160), s = lines, n = 1 }) -- 2 + 160 + 4 * 17 = 230 bytes
    end
    local kept = Share.CleanReport(r).e
    eq(#kept, 8, "8 * 230 = 1,840 bytes fit, a 9th would take 2,070")
    eq(kept[8].x, "C8", "the last ones dropped")
    r.e = { { m = "no context", n = 1 }, { x = "x", n = 1 }, { x = "x", m = "m", n = 0 }, { x = "x", m = "m", n = 1.5 },
        { x = "", m = "m", n = 1 }, "junk", { x = "ok", m = "kept", n = 2 } }
    local left = Share.CleanReport(r).e
    eq(#left, 1)
    eq(left[1].x, "ok")
    eq(left[1].s, nil, "no stack lines, none kept")
end)

test("stack lines that break the rule are dropped, the first 4 kept", function()
    local r = report()
    r.e[1].s = { "Catch/Stats.lua:1", "Interface/AddOns/Other/x.lua:2", "not a line", 5, "Core/Core.lua:3",
        "UI/Toast.lua:4", "Fishing/Mode.lua:5", "Pools/Judge.lua:6", ("A"):rep(80) .. "/x.lua:1" }
    same(Share.CleanReport(r).e[1].s,
        { "Catch/Stats.lua:1", "Core/Core.lua:3", "UI/Toast.lua:4", "Fishing/Mode.lua:5" })
end)

test("only the first 30 stack lines of an entry are looked at, valid or not", function()
    local r = report()
    r.e[1].s = {}
    for i = 1, 30 do
        r.e[1].s[i] = "not a line"
    end
    r.e[1].s[31] = "Catch/Stats.lua:1"
    eq(Share.CleanReport(r).e[1].s, nil, "a valid line past the first 30 is not reached")
    r.e[1].s[30] = "Catch/Stats.lua:1"
    same(Share.CleanReport(r).e[1].s, { "Catch/Stats.lua:1" }, "the 30th is")
end)

test("a raw text in a received report is cleaned again; unknown fields are gone", function()
    local r = report()
    r.e[1].m = "Interface/AddOns/Other/Hook.lua:7: whisper to 'Jane Doe' \208\154"
    r.e[1].x = "menu " .. ("z"):rep(100)
    r.extra, r.e[1].extra = "x", "y"
    local clean = Share.CleanReport(r)
    eq(clean.e[1].m, "?:7: whisper to '?' ??")
    eq(#clean.e[1].x, 64)
    eq(clean.extra, nil)
    eq(clean.e[1].extra, nil)
end)

test("a received report of thousands of broken entries costs only the first ones", function()
    local r = { v = 1, a = "1", e = {}, u = {} }
    for i = 1, 5000 do
        r.e[i] = { x = "", m = ("`"):rep(4096), n = 1 }
        r.u[i] = "x"
    end
    r.e[5001] = { x = "late", m = "late", n = 1 }
    local started = os.clock()
    eq(Share.CleanReport(r), nil, "the valid entry past the first 30 is not looked at")
    assert(os.clock() - started < 1, "took " .. (os.clock() - started) .. " s")
end)

test("any input never raises", function()
    for _, value in ipairs({ {}, { v = 1 }, { v = 1, a = "1", u = "x", e = 5 }, { v = 1, a = "1", e = { { s = "x" } } },
        { v = 1, a = "1", e = { { x = {}, m = {}, n = {} } } }, { v = 1, a = "1", u = { {}, true } } }) do
        Share.CleanReport(value)
    end
end)

test("the store, the sending copy and the codec keep r; the check ignores it", function()
    eq(Store.Accept(shared, rec("rrrrrrrr", report())), "new")
    local stored = shared.records["rrrrrrrr@0"]
    same(stored.r, report(), "stored")
    same(Store.ForSending(stored).r, report(), "sent")
    same(Share.Decode(Share.Encode(Store.ForSending(stored))).r, report(), "through the codec")
    eq(ns.CatchDB.CheckRecord(rec("ssssssss", "junk")), true, "a broken r refuses nothing")
    eq(Store.Accept(shared, rec("ssssssss", { v = 1, a = "1", u = { "x" } })), "new")
    eq(shared.records["ssssssss@0"].r, nil, "nothing left of it")
    eq(ns.CatchDB.Query(1415, "47", { range = 3, source = "all" }).players >= 2, true, "its catches count")
    local old = Store.ForSending(stored)
    old.r = nil
    eq(ns.CatchDB.CheckRecord(old), true, "a client before 041 relays it without r")
end)

test("the own record goes without r first, then without k, when it is over the size a peer takes", function()
    local record = rec("oooooooo", report())
    record.k = { n = { { l = "deDE", t = "Lachsschwarm", i = { 180656 }, v = 2 } }, s = {} }
    local limit = P.MAX_RECORD_BYTES
    local function overWith(field)
        return function(outgoing)
            return outgoing[field] and string.rep("x", limit + 1) or "fits"
        end
    end
    eq((P.OwnSendable(record, overWith("r"), true)), "fits", "sent without r")
    local seen = {}
    P.OwnSendable(record, function(outgoing)
        table.insert(seen, (outgoing.r and "r" or "-") .. (outgoing.k and "k" or "-"))
        return string.rep("x", limit + 1)
    end, true)
    eq(table.concat(seen, " "), "rk -k --", "r dropped before k")
    local sent = {}
    eq((P.OwnSendable(record, function(outgoing)
        table.insert(sent, outgoing)
        return "small"
    end, true)), "small", "a record that fits")
    same(sent[1].r, report(), "keeps r")
    sent = {}
    P.OwnSendable(record, function(outgoing)
        table.insert(sent, outgoing)
        return "small"
    end)
    eq(sent[1].r, nil, "without r unless asked")
    eq(#sent, 1, "encoded once")
end)

test("a report at every limit adds at most 2.5 KB to the record before compression", function()
    local seed = 7
    local function noise(n)
        local out = {}
        for i = 1, n do
            seed = (seed * 1103515245 + 12345) % 2147483648
            out[i] = string.char(97 + seed % 26)
        end
        return table.concat(out)
    end
    local r = { v = 1, a = ("9"):rep(32), u = {}, e = {} }
    for i = 1, 16 do
        r.u[i] = 2147483647 - i
    end
    for i = 1, 10 do
        r.e[i] = { x = noise(20), m = noise(148), n = 999999999, -- 20 + 148 + 2 * 18 = 204 bytes of strings
            s = { noise(10) .. "/a.lua:1", noise(10) .. "/b.lua:2" } }
    end
    local clean = Share.CleanReport(r)
    eq(#clean.u, 16)
    eq(#clean.e, 10)
    -- Before compression (research R7), as the game's CBOR writes it (the tests' codec is not CBOR): a map entry "r"
    -- and the report's own bytes.
    local function head(n)
        return n < 24 and 1 or n < 256 and 2 or n < 65536 and 3 or 5
    end
    local function size(value)
        if type(value) == "string" then
            return head(#value) + #value
        elseif type(value) == "number" then
            return head(value)
        end
        local bytes, count = 0, 0
        for key, item in pairs(value) do
            count = count + 1
            bytes = bytes + (type(key) == "string" and size(key) or 0) + size(item)
        end
        return head(count) + bytes
    end
    local added = size("r") + size(clean)
    assert(added <= 2560, "added " .. added .. " bytes")
end)

test("the export carries every own unit's r with sharing on, and none with sharing off", function()
    fish_cast({ { FISH, 1 } })
    advance(5)
    local own = shared.records[shared.myID]
    own.r = report()
    local rolled = prove({ id = shared.myID, epoch = own.epoch + 7, seq = 2, r = report(),
        builds = { ["1.60.1"] = { ["1415:3:46"] = catch_cell(4, 1, { [FISH] = { 4, 4 } }) } } })
    shared.records[shared.myID .. "@" .. rolled.epoch] = rolled
    local units = exportedOwn()
    eq(#units, 2, "the live record and the one a roll kept")
    for _, unit in ipairs(units) do
        same(unit.r, report(), "with sharing on")
    end
    ns.Share.SetEnabled(false)
    local status = Share.GetStatus()
    eq(status.state, "off", "the node sends nothing")
    units = exportedOwn()
    eq(#units, 2, "the export still holds the own units")
    for _, unit in ipairs(units) do
        eq(unit.r, nil, "without r with sharing off")
    end
    ns.Share.SetEnabled(true)
end)
