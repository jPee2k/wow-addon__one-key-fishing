-- ShareProtocol.lua and ShareTransfer.lua: the merge of a received record, the import and the export as jobs
-- (specs/044-performance, FR-030, contracts/background-work.md): what a chunk holds, the same results as in one go, an
-- error that ends only its record or transfer.

local FISH = 6291
load_addon()
advance(0)

local Share, Store, P = ns.Share, ns.Share.Store, ns.Share.private
local OWNER = "the owner"

local function rec(id, seq, secret)
    return prove({ id = id, epoch = 0, seq = seq, builds = { ["1.60.1"] = { ["1415:3:47"] =
        catch_cell(seq * 3, 1, { [FISH] = { seq * 3, seq * 4 } }) } } }, secret or OWNER, 512)
end

-- What the store tells the views: the keys of each SHARED_DATA_CHANGED.
local changed = {}
ns.On("SHARED_DATA_CHANGED", function(keys)
    table.insert(changed, table.concat(keys or { "all" }, "+"))
end)

-- Counts the chain links fn walks.
local function links(fn)
    local step, count = ns.ProofStep, 0
    ns.ProofStep = function(link)
        count = count + 1
        return step(link)
    end
    local result = fn()
    ns.ProofStep = step
    return count, result
end

-- A node over an empty store of its own whose jobs run through `work`.
local function NewNode(work)
    local store = { myID = "mmmmmmmm", mine = {}, records = {} }
    local node = Share.NewNode(store, { now = GetTime, time = function() return 777 end, after = C_Timer.After,
        work = work, send = function() end, broadcast = function() end, forEachFriend = function() end,
        canSend = function() return true end, absorbed = function() return {} end,
        seedEpoch = function() return 0 end, encode = Share.Encode, decode = Share.Decode })
    return node, store
end

-- A session with w:X in which the node wants the given records, which then arrive.
local function Arrive(node, records, sid)
    sid = sid or "xx"
    local entries = {}
    for _, record in ipairs(records) do
        table.insert(entries, record.id .. ".0." .. record.seq)
    end
    node:Receive("w:X", "group", sum_text(sid))
    node:Receive("w:X", "group", "D" .. sid .. " " .. ns.BASE32 .. " " .. table.concat(entries, " "))
    node:Receive("w:X", "group", "W" .. sid)
    for _, record in ipairs(records) do
        node:Receive("w:X", "group", "R" .. sid .. " " .. (record.raw or Share.Encode(record)))
    end
end

-- A runner that only keeps the job, so the test calls its chunks.
local function Held()
    local job = {}
    return job, function(name, step)
        eq(job.step, nil, "never started again while its chunks run")
        job.name, job.step = name, step
    end
end

local function Loop(_, step)
    while step() do end
end

test("a record is merged in chunks: its decode and check, its chain, its store", function()
    local job, work = Held()
    local node, store = NewNode(work)
    eq(Store.Accept(store, rec("kkkkkkkk", 3), 100), "new")
    changed = {}
    Arrive(node, { rec("kkkkkkkk", 13) })
    eq(job.name, "merge")
    local walked, more = links(job.step)
    eq(walked, 0, "the decode and the check")
    eq(more, true)
    for _, expected in ipairs({ 4, 4, 2 }) do
        walked, more = links(job.step)
        eq(walked, expected, "links of the chunk")
        eq(more, true)
        eq(store.records["kkkkkkkk@0"].seq, 3, "not stored yet")
        eq(#changed, 0, "no message yet")
    end
    walked, more = links(job.step)
    eq(walked, 0, "the store")
    eq(more, false, "done")
    eq(store.records["kkkkkkkk@0"].seq, 13)
    eq(table.concat(changed, ","), "kkkkkkkk@0")
end)

test("the merges give the stored records and messages of a merge in one go, in the order they came", function()
    for _, work in ipairs({ Loop, work_runner() }) do
        local node, store = NewNode(work)
        Store.Accept(store, rec("kkkkkkkk", 3), 100)
        Store.Accept(store, rec("llllllll", 5), 100)
        changed = {}
        Arrive(node, { rec("nnnnnnnn", 2), rec("kkkkkkkk", 9), rec("llllllll", 8, "a forger"), rec("oooooooo", 1) })
        advance(0)
        eq(#node.merges, 0)
        eq(table.concat(changed, ","), "nnnnnnnn@0,kkkkkkkk@0,oooooooo@0", "one message a stored record")
        eq(store.records["llllllll@0"].seq, 5, "a chain that does not continue the held version is refused")
        eq(node.peers["w:X"].ignored, nil, "which is no fault of the sender")
        for id, seq in pairs({ nnnnnnnn = 2, kkkkkkkk = 9, oooooooo = 1 }) do
            local expected = rec(id, seq)
            expected.seen = 777
            same(store.records[id .. "@0"], expected, id)
        end
    end
end)

-- Review round 1: whether a chain has to be walked is asked in the chunk that stores, since another job (an import, the
-- seed check) may have changed the store after the record's check.
test("a version held that goes between the check and the store: the seed's proof is asked for then", function()
    for _, secret in ipairs({ OWNER, "a forger" }) do
        local job, work = Held()
        local node, store = NewNode(work)
        local absorbed = { kkkkkkkk = { [0] = 5 } }
        node.env.absorbed = function() return absorbed end
        eq(Store.Accept(store, rec("kkkkkkkk", 20), 100, {}), "new")
        local seedProof = ns.SeedData.proofs
        ns.SeedData.proofs = { kkkkkkkk = { [0] = rec("kkkkkkkk", 5).proof } }
        table.insert(node.merges, { address = "w:X", peer = node:Peer("w:X", "group"),
            data = Share.Encode(rec("kkkkkkkk", 13, secret)),
            session = { ourWants = { ["kkkkkkkk@0"] = 30 }, received = {} } }) -- wanted, then sent an older one
        node:ScheduleMerge()
        eq((links(job.step)), 0, "13 is older than the version held: no chain to walk")
        store.records["kkkkkkkk@0"] = nil -- as an eviction does
        local walked = links(function() while job.step() do end end)
        ns.SeedData.proofs = seedProof
        eq(walked, 8, "13 down to the seed's 5")
        eq(store.records["kkkkkkkk@0"] ~= nil, secret == OWNER, secret)
        eq(node.peers["w:X"].ignored, secret ~= OWNER and true or nil, secret)
    end
end)

test("a record that fails its check stores nothing and its sender is ignored", function()
    local node, store = NewNode(Loop)
    local broken = rec("kkkkkkkk", 3)
    broken.builds["1.60.1"]["1415:3:47"].c = -1
    changed = {}
    Arrive(node, { broken })
    eq(next(store.records), nil)
    eq(#changed, 0)
    eq(node.peers["w:X"].ignored, true)
end)

test("a chunk that raises an error drops its record, ignores the sender, and the next record is merged", function()
    local node, store = NewNode(work_runner())
    local start = node.MergeStart
    node.MergeStart = function(self, item)
        if item.data:find("^QUJD") then
            error("not foreseen")
        end
        return start(self, item)
    end
    node:Receive("w:Y", "group", sum_text("yy"))
    node:Receive("w:Y", "group", "Dyy " .. ns.BASE32 .. " kkkkkkkk.0.3")
    node:Receive("w:Y", "group", "Wyy")
    node:Receive("w:Y", "group", "Ryy QUJD")
    table.insert(node.merges, { address = "w:X", peer = node:Peer("w:X", "group"), data = Share.Encode(
        rec("nnnnnnnn", 2)), session = { ourWants = { ["nnnnnnnn@0"] = 2 }, received = {} } })
    advance(0)
    eq(node.peers["w:Y"].ignored, true)
    assert(store.records["nnnnnnnn@0"], "merged")
    eq(node.merging, false, "the next record starts the job again")
end)

-- Runs a transfer with its chunks called by hand; returns the chunks' links and the state after them.
local function Transfer(name, start)
    local job, work = Held()
    local old = P.transferEnv.work
    P.transferEnv.work = work
    local ok, err = pcall(start)
    P.transferEnv.work = old
    assert(ok, err)
    eq(job.name, name)
    local list, more = {}, true
    while more do
        local walked
        walked, more = links(job.step)
        table.insert(list, walked)
        assert(#list < 100, "the transfer ends")
    end
    return list, Share.TransferState()
end

test("an import: the checksum, then a record or PROOF_CHUNK links a chunk; a walk to the seed is marked", function()
    local store = { myID = "mmmmmmmm", mine = {}, records = {} }
    Store.Accept(store, rec("kkkkkkkk", 3), 100)
    ns.SeedData = { epoch = 1, absorbed = { nnnnnnnn = { [0] = 2 } }, resets = {}, cells = {},
        proofs = { nnnnnnnn = { [0] = proof_for(OWNER, 2, 512) } } }
    local text = P.ExportText({ Share.Encode(rec("kkkkkkkk", 9)), "QUJD", Share.Encode(rec("nnnnnnnn", 5)),
        Share.Encode(rec("mmmmmmmm", 4)), Share.Encode(rec("kkkkkkkk", 9)) })
    changed = {}
    local list, state = Transfer("import", function() Share.Import(text, store) end)
    eq(table.concat(list, ","), "0,0,4,2,0,0,3,0,0")
    same(state.result, { new = 2, known = 1, own = 1, refused = 1 }, "the tally")
    eq(table.concat(changed, ","), "kkkkkkkk@0,nnnnnnnn@0", "one message a stored record")
    eq(store.records["kkkkkkkk@0"].seq, 9)
    eq(store.records["nnnnnnnn@0"].seq, 5)
    eq(store.checked["nnnnnnnn@0"], ("5:%s:2:%s"):format(proof_for(OWNER, 5, 512), proof_for(OWNER, 2, 512)))
    eq(store.checked["kkkkkkkk@0"], nil, "the seed holds nothing of it")
    ns.SeedData = nil
end)

test("an export: one record a chunk, the text of the records in order", function()
    local store = { myID = "mmmmmmmm", mine = {}, records = {} }
    for i, id in ipairs({ "kkkkkkkk", "nnnnnnnn", "oooooooo" }) do
        Store.Accept(store, rec(id, 2), 100 + i)
    end
    local list, state = Transfer("export", function() Share.Export(store) end)
    eq(#list, 3)
    local tokens = {}
    for i, id in ipairs({ "oooooooo", "nnnnnnnn", "kkkkkkkk" }) do -- the newest seen first
        tokens[i] = Share.Encode(Store.ForSending(store.records[id .. "@0"]))
    end
    eq(state.export.text, P.ExportText(tokens))
    eq(state.export.records, 3)
end)

test("an error in a chunk ends the transfer with an answer, and a new one can start", function()
    local store = { myID = "mmmmmmmm", mine = {}, records = {} }
    Store.Accept(store, rec("kkkkkkkk", 3), 100)
    local get = Store.Get
    Store.Get = function(_, unit)
        if debug.traceback():find("AddRecord") then
            error("not foreseen")
        end
        return get(store, unit)
    end
    eq(Share.Export(store), true)
    advance(0)
    Store.Get = get
    eq(#take_errors(), 1)
    eq(Share.TransferState().state, "idle")
    eq(Share.TransferState().export.text, nil)
    eq(Share.Export(store), true, "a new export starts")
    advance(0)
    assert(Share.TransferState().export.text, "and ends")
end)
