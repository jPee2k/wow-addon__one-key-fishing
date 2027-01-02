-- CatchDB/CatchDB.lua (specs/044-performance, research R3): the own chain's marks and the own record's proof are built
-- by the job "marks", the proofs of the next versions by the job "proof gap", CHAIN_CHUNK links a chunk; all are the
-- links a walk from the secret gives, and a seq bump walks none.

local CHUNK, STEP, TOP = 4, 64, 4096
local JOB = "marks"
local ID = "k7f2q6xa"

local links = 0 -- the chain links walked since the last reset

-- A login with an own record at `seq`; chain: the saved chain, nil for none.
local function Login(seq, chain, proof)
    forget_addon()
    OneKeyFishingCharDB = {}
    OneKeyFishingDB = { shareNotice = true, shareNoticeChannel = true, shared = { myID = ID, mine = {}, records = {
        [ID] = { id = ID, epoch = 2, seq = seq, proof = proof, builds = { ["1.60.1"] = {
            ["1415:3:47"] = catch_cell(100, 0, { [6291] = { 100, 100 } }) } } } }, chain = chain } }
    load_addon(function()
        local step = ns.ProofStep
        ns.ProofStep = function(link)
            links = links + 1
            return step(link)
        end
    end)
    links = 0
end

local function own()
    return ns.db.shared.records[ID]
end

local known = {} -- secret -> its links

-- A cast with a catch, which bumps the seq when its minute has passed.
local function Bump()
    fishing_rank = 230
    player_map_id, player_map_position = 1415, { 0.43, 0.78 }
    fish_cast({ { 6291, 1 } })
end

-- Every link of the chain of `secret`, by its seq.
local function Links(secret)
    local list, link = known[secret] or {}, secret
    if not list[0] then
        for seq = TOP, 0, -1 do
            link = ns.ProofStep(link)
            list[seq] = link
        end
        known[secret] = list
    end
    return list
end

local function CheckMarks(chain, expected)
    eq(ns.CountKeys(chain.marks), TOP / STEP, "every mark")
    for mark = STEP, TOP, STEP do
        eq(chain.marks[mark], expected[mark], "mark " .. mark)
    end
end

-- The job's frames to its end; returns the most links of one frame.
local function RunJob(each)
    local most = 0
    while ns.Work.IsActive(JOB) do
        links = 0
        run_frame()
        most = math.max(most, links)
        if each then
            each()
        end
    end
    return most
end

local whole -- a chain with every mark, for the tests that need no build

test("the marks and the proof of every kind of seq are built CHAIN_CHUNK links a chunk", function()
    for _, seq in ipairs({ 0, 1, 63, 64, 65 }) do
        Login(seq, whole)
        whole = ns.db.shared.chain
        local expected = Links(whole.secret)
        local early = 0
        local most = RunJob(function()
            if own().proof == nil and ns.CatchDB.private.OwnProofReady() then
                early = early + 1
            end
        end)
        assert(most <= CHUNK, "links a chunk, seq " .. seq .. ": " .. most)
        eq(early, 0, "not offered before its proof")
        CheckMarks(whole, expected)
        eq(own().proof, expected[seq], "the proof of seq " .. seq)
        eq(ns.CatchDB.private.OwnProofReady(), true)
    end
end)

test("a mark is saved when its gap is done; a logout inside a gap goes on from the last mark", function()
    Login(1)
    local chain = ns.db.shared.chain
    local expected = Links(chain.secret)
    while ns.CountKeys(chain.marks) < 3 do
        run_frame()
    end
    run_frame() -- inside the next gap
    local saved = { epoch = chain.epoch, secret = chain.secret, top = chain.top, marks = {} }
    for mark, link in pairs(chain.marks) do
        saved.marks[mark] = link
    end
    eq(ns.CountKeys(saved.marks), 3)
    Login(1, saved)
    local walked = 0
    RunJob(function() walked = walked + links end)
    eq(walked, (TOP - 3 * STEP) + (STEP - 1), "from the third mark down, then the proof")
    CheckMarks(ns.db.shared.chain, expected)
    eq(own().proof, expected[1])
end)

test("every mark but no own proof, a logout between the two: the next login gives the proof without a bump", function()
    Login(5, whole)
    eq(own().proof, nil)
    eq(ns.CatchDB.private.OwnProofReady(), false)
    advance(0)
    eq(own().proof, Links(whole.secret)[5])
    Login(5, whole, Links(whole.secret)[5])
    eq(ns.Work.IsActive(JOB), false, "nothing to do")
end)

-- Review round 1: saved data damaged outside the game.
test("a mark missing among the others gives no proof, no error and no job that never ends", function()
    for _, seq in ipairs({ 100, 128 }) do
        local marks = {}
        for mark, link in pairs(whole.marks) do
            marks[mark] = link
        end
        marks[128] = nil
        Login(seq, { epoch = 2, secret = whole.secret, marks = marks, top = TOP })
        eq(ns.Work.IsActive(JOB), true, "the proof is missing")
        run_frame()
        eq(ns.Work.IsActive(JOB), false, "ended at seq " .. seq)
        eq(own().proof, nil)
        eq(#ns.db.errors, 0)
    end
end)

test("a bump during the walk to the proof leaves the proof of the new seq", function()
    Login(1, whole)
    local expected = Links(whole.secret)
    run_frame()
    eq(own().proof, nil, "on its way")
    Bump()
    eq(own().seq, 2)
    eq(own().proof, expected[2])
    advance(0)
    eq(own().proof, expected[2], "and it stays")
end)

test("a roll before the marks are ready completes them at once; the new chain gets marks of its own", function()
    Login(3)
    local old, record = ns.db.shared.chain, own()
    local expected = Links(old.secret)
    for _ = 1, 20 do
        run_frame() -- inside a gap of the old chain
    end
    ns.CatchDB.private.Roll()
    CheckMarks(old, expected)
    eq(record.proof, expected[3], "the kept record's proof")
    local chain = ns.db.shared.chain
    assert(chain ~= old, "a new chain")
    eq(ns.CountKeys(chain.marks), 0)
    advance(0)
    CheckMarks(chain, Links(chain.secret))
    eq(own().proof, Links(chain.secret)[0])
end)

test("a new chain while the job is inside a gap of the old one starts from its own top", function()
    Login(3)
    local chain = ns.db.shared.chain
    own().builds = {} -- nothing to keep: the old marks are not completed
    for _ = 1, 20 do
        run_frame()
    end
    ns.CatchDB.private.Roll()
    assert(ns.db.shared.chain ~= chain and ns.CountKeys(chain.marks) < 3, "the old chain is left as it was")
    chain = ns.db.shared.chain
    advance(0)
    CheckMarks(chain, Links(chain.secret))
end)

test("an error in a chunk ends the job; the next bump starts it again", function()
    Login(1)
    local step = ns.ProofStep
    run_frame()
    ns.ProofStep = function() error("not foreseen") end
    run_frame()
    ns.ProofStep = step
    eq(#take_errors(), 1)
    eq(ns.Work.IsActive(JOB), false)
    Bump()
    eq(ns.Work.Numbers(JOB).runs, 2, "started by the bump")
    advance(0)
    eq(own().proof, Links(ns.db.shared.chain.secret)[2])
end)

---------------------------------------------------------------------------
-- The proof gap
---------------------------------------------------------------------------
local GAP = "proof gap"

-- The links the next `count` bumps walk themselves, the job run between them; each proof is checked.
local function BumpLinks(count)
    local expected, walked = Links(ns.db.shared.chain.secret), 0
    for _ = 1, count do
        advance(0)
        links = 0
        ns.CatchDB.private.BumpSeq()
        walked = walked + links
        eq(own().proof, expected[own().seq], "the proof of seq " .. own().seq)
    end
    return walked
end

test("with the gaps filled between the bumps no bump walks a link, over two whole gaps and their marks", function()
    Login(3, whole, Links(whole.secret)[3])
    eq(BumpLinks(2 * STEP + 5), 0)
    eq(own().seq, 2 * STEP + 8)
end)

test("the job walks CHAIN_CHUNK links a chunk; the bump onto a mark starts the gap above it", function()
    Login(3, whole, Links(whole.secret)[3])
    local walked, most = 0, 0
    while ns.Work.IsActive(GAP) do
        links = 0
        run_frame()
        walked, most = walked + links, math.max(most, links)
    end
    eq(most, CHUNK)
    eq(walked, STEP - 4, "seq 63 down to 4")
    Login(STEP - 1, whole, Links(whole.secret)[STEP - 1])
    eq(ns.Work.IsActive(GAP), false, "the next version is a mark: nothing to walk")
    links = 0
    ns.CatchDB.private.BumpSeq()
    eq(links, 0, "the mark's proof is the mark")
    eq(ns.Work.IsActive(GAP), true)
    advance(0)
    eq(links, STEP - 1, "the gap above it")
end)

test("a bump before the gap is filled walks its proof itself; none is prepared above the chain's top", function()
    Login(3, whole, Links(whole.secret)[3])
    run_frame()
    links = 0
    ns.CatchDB.private.BumpSeq()
    eq(own().proof, Links(whole.secret)[4])
    eq(links, STEP - 4)
    Login(TOP - 1, whole, Links(whole.secret)[TOP - 1])
    ns.CatchDB.private.BumpSeq()
    eq(own().proof, Links(whole.secret)[TOP])
    advance(0)
    eq(ns.Work.Numbers(GAP), nil, "never started")
end)

test("a roll leaves the old chain's gap behind", function()
    Login(3, whole, Links(whole.secret)[3])
    run_frame()
    ns.CatchDB.private.Roll()
    advance(0)
    local secret = ns.db.shared.chain.secret
    assert(secret ~= whole.secret, "a new chain")
    eq(own().proof, Links(secret)[0])
    eq(BumpLinks(3), 0)
end)

test("an error in a chunk of the gap: the next bump is right and starts the job again", function()
    Login(3, whole, Links(whole.secret)[3])
    local step = ns.ProofStep
    ns.ProofStep = function() error("not foreseen") end
    run_frame()
    ns.ProofStep = step
    eq(#take_errors(), 1)
    ns.CatchDB.private.BumpSeq()
    eq(own().proof, Links(whole.secret)[4])
    eq(ns.Work.IsActive(GAP), true)
    eq(BumpLinks(3), 0)
end)

test("a seq that waits for its minute has its proof at once when it is sent", function()
    Login(3, whole, Links(whole.secret)[3])
    advance(0)
    Bump()
    Bump()
    links = 0
    ns.CatchDB.FlushSeq()
    eq(links, 0)
    eq(own().proof, Links(whole.secret)[own().seq])
end)
