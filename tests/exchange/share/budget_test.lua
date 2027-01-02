-- Share.lua and ShareProtocol.lua: a version chain is walked PROOF_CHUNK links a chunk (US3 of
-- specs/010-exchange-forever-fixes), in a merge and in the login check of the seed's copies; how many chunks a frame
-- takes is ns.Work's (spec 044).

local FISH = 6291
player_map_id = 1415
player_map_position = { 0.43, 0.78 }
fishing_rank = 230
load_addon()

local Store, P = ns.Share.Store, ns.Share.private
local shared = ns.db.shared
local CHUNK = P.PROOF_CHUNK

-- Another player's record at `seq` with `catches` catches (10 s each), its proof from `secret`.
local function other(seq, catches, secret)
    return prove({ id = "oooooooo", epoch = 0, seq = seq,
        builds = { ["1.60.1"] = { ["1415:3:47"] = catch_cell(catches, 0, { [FISH] = { catches, catches } }) } } },
        secret or "the owner", 512)
end

-- Counts the ProofStep calls fn makes.
local function steps(fn)
    local step, count = ns.ProofStep, 0
    ns.ProofStep = function(link)
        count = count + 1
        return step(link)
    end
    fn()
    ns.ProofStep = step
    return count
end

-- A node with a 40-link walk queued: the held seq 3, a record at seq 43 received from w:X.
local function NodeWithWalk(clock)
    shared.records["oooooooo@0"] = nil
    local node = ns.Share.NewNode(shared, { now = GetTime, time = GetTime, after = C_Timer.After,
        work = work_runner(),
        send = function() end, broadcast = function() end, clock = clock,
        forEachFriend = function() end, canSend = function() return true end, absorbed = function() return {} end,
        seedEpoch = function() return 0 end, encode = ns.Share.Encode, decode = ns.Share.Decode })
    eq(Store.Accept(shared, other(3, 15), 100), "new", "held")
    node:Receive("w:X", "group", sum_text("xx"))
    node:Receive("w:X", "group", "Dxx " .. ns.BASE32 .. " oooooooo.0.43")
    node:Receive("w:X", "group", "Wxx")
    node:Receive("w:X", "group", "Rxx " .. ns.Share.Encode(other(43, 100)))
    eq(#node.merges, 1, "one record queued")
    node:MergeOne() -- the decode and the first check: starts the walk
    return node
end

-- Runs MergeOne until the queue is empty; returns the calls and the most links one call walked.
local function Finish(node)
    local calls, most = 0, 0
    while #node.merges > 0 do
        calls = calls + 1
        most = math.max(most, steps(function() node:MergeOne() end))
        assert(calls < 100, "the walk ends")
    end
    return calls, most
end

test("a chunk is 4 links", function()
    eq(CHUNK, 4, "PROOF_CHUNK")
end)

test("a merge walks one chunk of links a call, whatever the clock says, and ends stored", function()
    for _, clock in ipairs({ false, function() return 0 end }) do
        local node = NodeWithWalk(clock or nil)
        local calls, most = Finish(node)
        eq(most, CHUNK, "one chunk per call")
        eq(calls, 11, "40 links in 10 chunks, then the store")
        eq(shared.records["oooooooo@0"].seq, 43, "stored once checked")
        eq(node.peers["w:X"].ignored, nil, "an honest sender")
    end
end)

test("the login check of the seed's copies walks one chunk a step", function()
    shared.records["oooooooo@0"] = other(43, 100)
    ns.SeedData = { epoch = 1, absorbed = { oooooooo = { [0] = 3 } }, resets = {}, cells = {},
        proofs = { oooooooo = { [0] = other(3, 15).proof } } }
    local work = Store.SeedChainWork(shared)
    eq(#work, 1, "one copy to walk")
    local calls, done = 0, nil
    while not done do
        calls = calls + 1
        eq(steps(function() done = Store.CheckSeedChains(shared, work, CHUNK) end), CHUNK, "one chunk")
    end
    eq(calls, 10, "40 links")
    eq(shared.records["oooooooo@0"].seq, 43, "the real copy stays")
    ns.SeedData = nil
end)
