-- Exchange/ShareNode.lua (specs/044-performance, research R12): the own record is encoded when a peer wants it; whether
-- it can be offered is told by the size of its last encode while that is far below the limit.

load_addon()

local Share, P = ns.Share, ns.Share.private
local Store = Share.Store
local ME, FISH = "aaaaaaaa", 6291
local LIMIT = P.MAX_RECORD_BYTES
ns.db.settings.shareDB = true

local encodes, size, sent, cleaned = 0, nil, {}, 0

local function NewNode()
    local cell = catch_cell(40, 0, { [FISH] = { 40, 40 } })
    cell.t = 300 -- within what 5 steps of the seq allow, and casts enough for 40 of them
    local record = prove({ id = ME, epoch = 0, seq = 5, builds = { ["1.60.1"] = { ["1415:3:47"] = cell } } })
    local store = { myID = ME, records = { [ME] = record } }
    encodes, size, sent = 0, 1000, {}
    local node = Share.NewNode(store, { now = GetTime, time = time, after = C_Timer.After, work = ns.Work.Run,
        send = function(_, text) table.insert(sent, text) end, broadcast = function() end,
        forEachFriend = function() end, canSend = function() return true end, absorbed = function() return {} end,
        seedEpoch = function() return 0 end, decode = Share.Decode,
        encode = function(outgoing)
            encodes = encodes + 1
            local bytes = type(size) == "function" and size(outgoing) or size
            return ("A"):rep(bytes)
        end })
    return node, record
end

local UNIT = ME .. "@0"
local function Bump(record)
    record.seq = record.seq + 1
    prove(record)
end

test("the first summary encodes once, a changed record not until it is wanted", function()
    local node, record = NewNode()
    eq(node:Summary().units[UNIT], 5)
    eq(encodes, 1)
    local hash = node:Summary().wholeText
    for _ = 1, 3 do
        Bump(record)
        eq(node:Summary().units[UNIT], record.seq)
    end
    eq(encodes, 1)
    assert(node:Summary().wholeText ~= hash, "the hashes follow")
    eq(#node:OwnData(record), 1000)
    node:OwnData(record)
    eq(encodes, 2, "wanted: once per version")
end)

test("the hashes are those of an encode at every version", function()
    local node, record = NewNode()
    node:Summary()
    Bump(record)
    local lazy = node:Summary().wholeText
    local fresh = NewNode()
    fresh.store.records[ME].seq = record.seq
    prove(fresh.store.records[ME])
    eq(fresh:Summary().wholeText, lazy)
end)

test("from three quarters of the limit on every version is encoded at once", function()
    local node, record = NewNode()
    size = LIMIT * 3 / 4
    node:Summary()
    Bump(record)
    node:Summary()
    eq(encodes, 2)
    size = LIMIT * 3 / 4 - 1
    Bump(record)
    node:Summary()
    eq(encodes, 3, "the last encode was at the bound")
    Bump(record)
    node:Summary()
    eq(encodes, 3)
end)

test("the cheap tests still withdraw the offer without an encode", function()
    local node, record = NewNode()
    node:Summary()
    Bump(record)
    local proof = record.proof
    record.proof = nil
    eq(node:Summary().units[UNIT], nil, "no proof")
    record.proof = proof
    eq(node:Summary().units[UNIT], record.seq)
    with({ { ns.CatchDB, "IsBlocked", function() return true end } }, function()
        Bump(record)
        eq(node:Summary().units[UNIT], nil, "blocked")
    end)
    Bump(record)
    for i = 1, 1001 do
        record.builds["1.60.1"][(8000 + i) .. ":0:x"] = catch_cell(1, 0)
    end
    eq(node:Summary().units[UNIT], nil, "a peer's check would refuse it")
    eq(encodes, 1)
end)

test("a later encode over the limit drops r, then k, then the offer", function()
    local node, record = NewNode()
    record.r = { v = 1, a = ns.version, u = { 5 } }
    record.k = { n = {}, s = { { m = 1415, x = 5000, y = 5000, i = { ns.GameData.Pools.ORDER[1] }, v = 2 } } }
    node:Summary()
    Bump(record)
    size = function(outgoing) return outgoing.r and LIMIT + 1 or 2000 end
    eq(#node:OwnData(record), 2000)
    eq(encodes, 3, "without r")
    Bump(record)
    size = function(outgoing) return (outgoing.r or outgoing.k) and LIMIT + 1 or 2000 end
    eq(#node:OwnData(record), 2000)
    eq(encodes, 6, "without k")
    Bump(record)
    eq(node:Summary().units[UNIT], record.seq, "offered on the last size")
    size = LIMIT + 1
    eq(node:OwnData(record), false)
    local before = encodes
    eq(node:Summary(true).units[UNIT], nil, "out of the summary at once")
    eq(node:Summary(true).units[UNIT], nil)
    eq(encodes, before, "not encoded again for this version")
end)

test("a roll's new unit is encoded for its first offer", function()
    local node, record = NewNode()
    node:Summary()
    record.epoch, record.seq = 1, 2
    prove(record)
    eq(node:Summary().units[ME .. "@1"], 2)
    eq(encodes, 2)
end)

test("the record's knowledge is cleaned once a summary", function()
    local node, record = NewNode()
    node:Summary()
    record.k = setmetatable({}, { __index = function(_, key)
        if key == "n" then
            cleaned = cleaned + 1
        end
        return {}
    end })
    Bump(record)
    cleaned = 0
    node:Summary()
    local once = cleaned
    cleaned = 0
    Store.ForSending(record)
    eq(once, cleaned)
end)

test("with sharing off the game's node encodes nothing, an export still does, without r", function()
    player_map_id, player_map_position, fishing_rank = 1415, { 0.43, 0.78 }, 230
    fish_cast({ { FISH, 1 } })
    advance(120)
    Share.SetEnabled(false)
    local count, encode, reports = 0, Share.Encode, 0
    Share.Encode = function(record)
        count = count + 1
        reports = reports + (record.r and 1 or 0)
        return encode(record)
    end
    fish_cast({ { FISH, 1 } })
    advance(1200)
    eq(count, 0)

    eq(Share.Export(), true)
    advance(5)
    assert(count > 0, "the export encodes")
    assert(Share.TransferState().export.text, "exported")
    eq(reports, 0)
    Share.Encode = encode
end)
