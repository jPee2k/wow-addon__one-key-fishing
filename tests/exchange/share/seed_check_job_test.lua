-- ShareGame.lua: the login's check of the stored records against the seed as the job "seed check"
-- (specs/044-performance, FR-006 to FR-009, FR-031): chunks of PROOF_CHUNK links, nothing at the second login, the
-- marks kept through a logout, the line of the debug report.

local FISH = 6291
local IDS = { "aaaaaaaa", "bbbbbbbb", "cccccccc" }
local HELD, SEQ = 3, 13 -- ten links a record

local links = 0

local function rec(id)
    return prove({ id = id, epoch = 0, seq = SEQ, seen = 1, builds = { ["1.60.1"] = { ["1415:3:47"] =
        catch_cell(20, 0, { [FISH] = { 20, 20 } }) } } }, "the owner", 512)
end

-- A login with the saved data `db`; the seed holds each unit up to HELD. Counts the links from here on in `links`.
local function Login(db)
    forget_addon()
    OneKeyFishingDB, OneKeyFishingCharDB = db, {}
    load_addon(function()
        local absorbed, proofs = {}, {}
        for _, id in ipairs(IDS) do
            absorbed[id], proofs[id] = { [0] = HELD }, { [0] = proof_for("the owner", HELD, 512) }
        end
        ns.SeedData = { epoch = 1, absorbed = absorbed, proofs = proofs, resets = {}, cells = {} }
        -- Only the check's links: the own chain's marks walk theirs through the same function.
        local check = ns.Share.Store.CheckSeedChains
        ns.Share.Store.CheckSeedChains = function(...)
            local step = ns.ProofStep
            ns.ProofStep = function(link)
                links = links + 1
                return step(link)
            end
            local done = check(...)
            ns.ProofStep = step
            return done
        end
    end)
    links = 0
end

local function Data(sharing)
    local db = { shareNotice = true, shareNoticeChannel = true, settings = { shareDB = sharing },
        shared = { mine = {}, records = {} } }
    return db
end

local function WithRecords(db)
    for _, id in ipairs(IDS) do
        db.shared.records[id .. "@0"] = rec(id)
    end
    return db
end

local function Line()
    for _, line in ipairs(ns.Share.Describe()) do
        if line:find("^seed check") then
            return line
        end
    end
end

Login(Data(true)) -- an account with nothing stored; loads the helpers' ProofStep

test("an empty store starts no job", function()
    eq(ns.Work.IsActive("seed check"), false)
    eq(ns.Work.Numbers("seed check"), nil)
    eq(ns.db.shared.checked, nil, "no table made")
    eq(Line(), "seed check at this login: 0 records, 0 links, not measured; marks held 0")
end)

test("the check runs as a job, PROOF_CHUNK links a chunk; the second login walks nothing", function()
    Login(WithRecords(Data(true)))
    eq(ns.Work.IsActive("seed check"), true)
    eq(links, 0, "nothing in the login's own frame")
    advance(0)
    eq(ns.Work.IsActive("seed check"), false)
    eq(links, 30, "three records of ten links")
    eq(ns.Work.Numbers("seed check").chunks, 9, "three chunks of at most four links a record")
    eq(ns.CountKeys(ns.db.shared.checked), 3)
    eq(Line(), "seed check at this login: 3 records, 30 links, not measured; marks held 0")

    Login(OneKeyFishingDB)
    eq(ns.Work.IsActive("seed check"), false, "no job")
    advance(0)
    eq(links, 0, "no link")
    eq(Line(), "seed check at this login: 0 records, 0 links, not measured; marks held 3")
end)

test("a logout in the middle keeps the finished records' marks", function()
    Login(WithRecords(Data(true)))
    local step = 0
    while ns.CountKeys(ns.db.shared.checked or {}) < 1 do
        step = step + 1
        assert(step < 50, "a record is done")
        run_frame()
    end
    Login(OneKeyFishingDB)
    eq(#(ns.Share.Store.SeedChainWork(ns.db.shared)), 2, "only the other two are walked")
    advance(0)
    eq(links, 20)
end)

test("with sharing off the records are checked once all the same", function()
    Login(WithRecords(Data(false)))
    advance(0)
    eq(links, 30)
    Login(OneKeyFishingDB)
    advance(0)
    eq(links, 0)
end)

test("the report's line gives the ms of a link: the job's work divided by its links", function()
    with({ { _G, "profile_ms", 0 }, { _G, "profile_step", 0.6 } }, function()
        Login(WithRecords(Data(true)))
        advance(0)
        local numbers = ns.Work.Numbers("seed check")
        eq(Line(), ("seed check at this login: 3 records, 30 links, %.2f ms a link; marks held 0"):format(
            numbers.workMs / 30))
    end)
end)

test("/okf share, whose lines are localized, has no line of the check", function()
    chat = {}
    ns.Share.PrintStatus()
    eq(chat_count("seed check"), 0)
end)
