-- Share.lua: the checked mark of a stored record (specs/044-performance, data-model.md "db.shared.checked"): a record
-- whose chain was walked to the seed's proof is not walked again while neither version changed.

local FISH = 6291
load_addon()
advance(0)

local Share, Store = ns.Share, ns.Share.Store
local OWNER = "the owner"
local A, B = "aaaaaaaa", "bbbbbbbb"
local HELD = 3 -- the seq the seed holds of every unit here

-- A record of `id` at `seq`, its proof from `secret`.
local function rec(id, seq, secret)
    return prove({ id = id, epoch = 0, seq = seq, builds = { ["1.60.1"] = { ["1415:3:47"] =
        catch_cell(seq * 3, 0, { [FISH] = { seq * 3, seq * 3 } }) } } }, secret or OWNER, 512)
end

local function proof(seq)
    return proof_for(OWNER, seq, 512)
end

-- A store with the given records (others' units), and a seed that holds each unit up to HELD.
local function StoreWith(...)
    local store = { myID = "mmmmmmmm", mine = {}, records = {} }
    local absorbed, proofs = {}, {}
    for _, record in ipairs({ ... }) do
        store.records[record.id .. "@0"] = record
        absorbed[record.id], proofs[record.id] = { [0] = HELD }, { [0] = proof(HELD) }
    end
    ns.SeedData = { epoch = 1, absorbed = absorbed, proofs = proofs, resets = {}, cells = {} }
    return store
end

local function MarkText(seq)
    return ("%d:%s:%d:%s"):format(seq, proof(seq), HELD, proof(HELD))
end

-- Counts the chain links fn walks.
local function links(fn)
    local step, count = ns.ProofStep, 0
    ns.ProofStep = function(link)
        count = count + 1
        return step(link)
    end
    fn()
    ns.ProofStep = step
    return count
end

-- The login's check, whole: the number of records walked and the number left out.
local function Check(store)
    local work, marked = Store.SeedChainWork(store)
    local walked = #work
    Store.CheckSeedChains(store, work)
    return walked, marked
end

test("a walk that ends well writes the mark, and a second pass walks nothing", function()
    local store = StoreWith(rec(A, 9), rec(B, 12))
    eq(store.checked, nil, "data of 1.12.0: no table")
    eq(Check(store), 2, "both walked once")
    eq(store.checked[A .. "@0"], MarkText(9))
    eq(store.checked[B .. "@0"], MarkText(12))
    local walked, marked
    eq(links(function() walked, marked = Check(store) end), 0, "no link the second time")
    eq(walked, 0, "nothing to walk")
    eq(marked, 2, "both left out")
    eq(Share.private.Pending(store, A .. "@0", store.records[A .. "@0"]), false, "not pending: sent and continued")
end)

test("a change of the record, of the seed or of the mark walks the chain again", function()
    local unit = A .. "@0"
    local function Again(what, change)
        local store = StoreWith(rec(A, 9))
        Check(store)
        change(store)
        eq(#(Store.SeedChainWork(store)), 1, what)
    end
    Again("the record's seq", function(store) store.records[unit].seq = 10 end)
    Again("the record's proof", function(store) store.records[unit].proof = ("b"):rep(16) end)
    Again("the seed's seq", function() ns.SeedData.absorbed[A][0] = 4 end)
    Again("the seed's proof", function() ns.SeedData.proofs[A][0] = proof(4) end)
    Again("a number as the mark", function(store) store.checked[unit] = 7 end)
    Again("a table as the mark", function(store) store.checked[unit] = {} end)
    Again("another text", function(store) store.checked[unit] = "9:x:3:y" end)
    Again("no table of marks", function(store) store.checked = "damaged" end)
end)

test("a record that fails is deleted and has no mark", function()
    local store = StoreWith(rec(A, 9, "a forger"))
    store.checked = { [A .. "@0"] = "an old one" }
    eq(Check(store), 1)
    eq(store.records[A .. "@0"], nil, "deleted")
    eq(store.checked[A .. "@0"], nil, "no mark")
end)

test("a damaged table of marks is replaced at the first write", function()
    local store = StoreWith(rec(A, 9))
    store.checked = "damaged"
    Check(store)
    eq(store.checked[A .. "@0"], MarkText(9))
end)

test("a check cut short keeps the marks of the records it finished", function()
    local store = StoreWith(rec("aaaaaaaa", 7), rec("cccccccc", 7), rec("dddddddd", 7), rec("eeeeeeee", 7),
        rec("ffffffff", 7))
    local work = Store.SeedChainWork(store)
    for _ = 1, 3 do
        Store.CheckSeedChains(store, work, 2) -- 4 links a record: one and a half records
    end
    eq(ns.CountKeys(store.checked), 1, "one done, the second half walked")
    Store.CheckSeedChains(store, work, 2)
    eq(ns.CountKeys(store.checked), 2)
    local walked, marked = Check(store)
    eq(walked, 3, "the next login walks the other three")
    eq(marked, 2)
end)

test("a version stored during the walk of the older one keeps its own mark", function()
    local store = StoreWith(rec(A, 9))
    local work = Store.SeedChainWork(store)
    Store.CheckSeedChains(store, work, 2)
    eq(Store.Accept(store, rec(A, 20), 100), "newer", "continues the seed's version: the stored one is pending")
    eq(store.checked[A .. "@0"], MarkText(20))
    eq(Store.CheckSeedChains(store, work), true)
    eq(store.records[A .. "@0"].seq, 20, "the newer version stays")
    eq(store.checked[A .. "@0"], MarkText(20), "and its mark")
end)

test("a merge writes the mark of a version that continues a checked one or the seed's", function()
    local unit = A .. "@0"
    local store = StoreWith(rec(A, 9))
    Check(store)
    eq(Store.Accept(store, rec(A, 12), 100), "newer")
    eq(store.checked[unit], MarkText(12), "continues the checked version")
    eq(Store.Accept(store, rec(A, 15), 101, nil, store.records[unit]), "newer")
    eq(store.checked[unit], MarkText(15), "a merge that walked the chain itself")
    eq(Store.Accept(store, rec(A, 18), 102, nil, true), "newer")
    eq(store.checked[unit], nil, "a version nobody walked has none")
    eq(Store.Accept(store, rec(A, 19), 103), "newer")
    eq(store.checked[unit], nil, "nor one that continues it")
    eq(Check(store), 1, "walked at the next login")
    eq(store.checked[unit], MarkText(19))
    -- The version walked to is not the one stored any more: its mark says nothing of the new one.
    local older = store.records[unit]
    Store.Accept(store, rec(A, 21), 104, nil, true)
    eq(Store.Accept(store, rec(A, 23), 105, nil, older), "newer")
    eq(store.checked[unit], nil)
    -- A new unit: the walk went down to the seed's version.
    store.records[unit] = nil
    eq(Store.Accept(store, rec(A, 8), 106), "new")
    eq(store.checked[unit], MarkText(8))
end)

test("a unit the seed holds nothing of gets no mark and makes no table", function()
    local store = StoreWith()
    eq(Store.Accept(store, rec(A, 4), 100), "new")
    eq(Store.Accept(store, rec(A, 6), 101), "newer")
    eq(store.checked, nil)
    local walked, marked = Check(StoreWith())
    eq(walked, 0, "an empty store")
    eq(marked, 0)
end)

test("the mark goes with its record: cleanup, an eviction", function()
    local store = StoreWith(rec(A, 9), rec(B, 9))
    Check(store)
    store.records[A .. "@0"] = nil
    store.checked["cccccccc@0"], store.checked[B .. "@0"] = "of a unit long gone", 5
    Store.CleanUp(store)
    eq(next(store.checked), nil, "gone: the units not stored and the mark that is no text")

    store = StoreWith(rec(A, 9))
    Check(store)
    store.records[A .. "@0"].seen = 1
    for r = 1, 201 do
        local cells = {}
        for p = 1, 100 do
            cells[(6000 + p) .. ":1:" .. ("%02d"):format(r % 100)] = catch_cell(1, 0)
        end
        local id = ns.Base32(5000 + r, 8)
        store.records[id .. "@0"] = { id = id, epoch = 0, seq = 1, seen = 1000, proof = ("a"):rep(16),
            builds = { ["1.60.1"] = cells } }
    end
    Store.Evict(store)
    eq(store.records[A .. "@0"], nil, "evicted: a full store, seen longest ago")
    eq(store.checked[A .. "@0"], nil)
end)

test("the mark is never sent and never exported", function()
    local store = StoreWith(rec(A, 9))
    Check(store)
    local sent = Store.ForSending(store.records[A .. "@0"])
    eq(sent.checked, nil)
    eq(Share.Decode(Share.Encode(sent)).checked, nil)
    eq(Share.Export(store), true)
    advance(0)
    local text = Share.TransferState().export.text
    assert(text, "exported")
    for token in text:gmatch("[^:,]+") do
        local record = Share.Decode(token)
        if record then
            eq(record.checked, nil)
            eq(record.id, A)
        end
    end
end)
