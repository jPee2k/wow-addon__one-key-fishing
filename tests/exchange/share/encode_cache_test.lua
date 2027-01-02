-- Exchange/Share.lua Store.Encode (specs/044-performance, research R12): another player's stored record is encoded once
-- for every session and export that sends it.

load_addon()

local Share, P = ns.Share, ns.Share.private
local Store = Share.Store
local FISH = 6291

local store = { myID = "zzzzzzzz", records = {} }
ns.db.settings.shareDB = true

local encodes, encode = 0, Share.Encode
Share.Encode = function(record)
    encodes = encodes + 1
    return encode(record)
end

local function ID(i)
    return ("a"):rep(5) .. ns.BASE32:sub(math.floor(i / 1024) % 32 + 1, math.floor(i / 1024) % 32 + 1)
        .. ns.BASE32:sub(math.floor(i / 32) % 32 + 1, math.floor(i / 32) % 32 + 1)
        .. ns.BASE32:sub(i % 32 + 1, i % 32 + 1)
end

local function Accept(id, seq)
    eq(Store.Accept(store, prove({ id = id, epoch = 0, seq = seq, builds = { ["1.60.1"] = {
        ["1415:3:47"] = catch_cell(seq, 0, { [FISH] = { seq, seq } }) } } })), "new")
    return store.records[id .. "@0"]
end

test("a stored record is encoded once; a newer version again", function()
    local record = Accept(ID(1), 1)
    local text = Store.Encode(record, Share.Encode)
    eq(text, encode(Store.ForSending(record)))
    eq(Store.Encode(record, Share.Encode), text)
    eq(Store.Encode(record, Share.Encode), text)
    eq(encodes, 1)
    store.records[ID(1) .. "@0"] = nil
    local newer = Accept(ID(1), 2)
    assert(Store.Encode(newer, Share.Encode) ~= text)
    eq(encodes, 2)
end)

test("another encoder is never answered from the cache and leaves nothing in it", function()
    local record = store.records[ID(1) .. "@0"]
    eq(Store.Encode(record, function() return "own" end), "own")
    eq(Store.Encode(record, Share.Encode), encode(Store.ForSending(record)))
    local other = Accept(ID(2), 1)
    Store.Encode(other, function() return "own" end)
    eq(P.encoded[other], nil)
end)

test("the cache is weak, holds ENCODE_CACHE_RECORDS records and starts over above that", function()
    eq(getmetatable(P.encoded).__mode, "k")
    eq(P.ENCODE_CACHE_RECORDS, 50)
    wipe(store.records)
    local records, texts = {}, {}
    for i = 1, 60 do
        records[i] = Accept(ID(100 + i), 1)
    end
    for i, record in ipairs(records) do
        texts[i] = Store.Encode(record, Share.Encode)
        assert(ns.CountKeys(P.encoded) <= 50, "held: " .. ns.CountKeys(P.encoded))
    end
    for i, record in ipairs(records) do
        eq(Store.Encode(record, Share.Encode), texts[i], "record " .. i)
    end
end)

test("a failed encode is not kept", function()
    local record = Accept(ID(300), 1)
    local works = Share.Encode
    Share.Encode = function() return nil end
    eq(Store.Encode(record, Share.Encode), nil)
    Share.Encode = works
    assert(Store.Encode(record, Share.Encode))
end)

test("the sent copy of a record with knowledge, camp and talent parts goes through the codec unchanged", function()
    local kinds = ns.GameData.Pools.ORDER
    local cell = catch_cell(10, 2, { [FISH] = { 10, 12 } })
    cell.q = { ["1"] = { c = 4, m = 1, i = { [FISH] = { 4, 5 } } } }
    cell.l = { ["2"] = { c = 3, i = { [FISH] = { 3, 3 } } } }
    local record = { id = ID(400), epoch = 0, seq = 12, proof = ("b"):rep(16),
        builds = { ["1.60.1"] = { ["1415:3:47"] = cell }, unknown = { ["1415:3:48"] = catch_cell(1, 0) } },
        k = { n = { { l = "deDE", t = "Fischschwarm", i = { kinds[1], 5, kinds[2] }, v = 3 } }, s = {} } }
    local sent = Store.ForSending(record)
    same(sent.builds, { ["1.60.1"] = { ["1415:3:47"] = cell } })
    same(sent.k.n, { { l = "deDE", t = "Fischschwarm", i = { kinds[1], kinds[2] }, v = 3 } }, "known kinds only")
    same(Share.Decode(encode(sent)), sent)
end)
