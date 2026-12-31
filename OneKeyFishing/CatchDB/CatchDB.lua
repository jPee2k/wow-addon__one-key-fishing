-- CatchDB: what is caught where, account-wide, for the "What can be caught here" tab and the bundled seed
-- (SeedData.lua, written by npm run harvest). A place is "<mapID>:<skill range>:<cell>", numbers only, so
-- clients in every language agree. Every catch and miss in fishing mode goes into two tables of the same cell
-- shape: shared.mine (this account's catches, never reset) and the account's contribution record (what the
-- harvest reads; split by game version). See specs/002-local-catch-db/data-model.md.
-- The module spans the CatchDB/ folder: this file (places, the seed, the own record, its chain, roll and settle),
-- Checks.lua (other players' records), Index.lua (the indexes the views read), Views.lua (sums and queries) and
-- Events.lua (the game's events).
local _, ns = ...

local CatchDB = {}
ns.CatchDB = CatchDB
local P = {}
CatchDB.private = P -- internals shared by the CatchDB/*.lua files (not an API); exported at the end

local GRID = 10 -- cells per map side
-- The skill ranges follow the Fishing ranks (75 points each, as the caps of GameData/FishingSpells.lua; a test holds
-- them equal). They are part of the saved format: the place keys, the seed, other players' records, the harvest
-- (tools/harvest.mjs) and the key checks (Checks.lua, ranges 0-4) all read them, so they never change.
local RANGE_STEP = 75 -- skill points per range
local MAX_RANGE = 4 -- 300 and above
local MAX_PIECES = 20 -- pieces counted per catch and item, against bogus quantities
local MAX_AREAS = 8 -- subzones counted per cell (a, specs/005-catch-catalog research R4); a ninth is not added
local SEQ_INTERVAL = 60 -- seconds between bumps of the record's seq
-- Places of the own record before a new one rolls it (Roll below): a peer takes a record of up to 1,000 places and
-- 32 KB encoded. Measured with CBOR + Deflate + Base64 in Node: 34-47 bytes per place, so 500 places stay under
-- 24 KB even with hundreds of catches per cell.
-- Assumed (V18, accepted; 56 bytes a place seen at 15 places): ROLL_PLACES busy places encode in about 24 KB
local ROLL_PLACES = 500
local ID_LENGTH = 8 -- base32 characters (Data.lua)
CatchDB.ID_LENGTH = ID_LENGTH

-- The skill ranges, for the UI: range r is RANGE_STEP * r points of base rank and up; MAX_RANGE has no top.
CatchDB.RANGE_STEP, CatchDB.MAX_RANGE, CatchDB.RANGES = RANGE_STEP, MAX_RANGE, {}
for range = 0, MAX_RANGE do
    CatchDB.RANGES[range + 1] = range
end

-- The skill range of a Fishing rank (nil for none): the range of the place keys a cast writes, and the own range the
-- skill filter marks (specs/021-cumulative-skill-filter research R5).
function CatchDB.RangeOf(rank)
    if rank == nil then
        return nil
    end
    return math.min(MAX_RANGE, math.floor(rank / RANGE_STEP))
end

-- A skill range as a value of the skill filter (spec 021 research R1): 0 to 3 themselves; 300+ and no range are
-- "all", the filter's last value, which sums every range (the views read a range r as the ranges 0 to r).
function CatchDB.SkillFilter(range)
    if range == nil or range >= MAX_RANGE then
        return "all"
    end
    return range
end

-- State shared by the CatchDB/*.lua files lives on P (reassigned, so never re-bound into a local):
--   P.version   grows with every change the views must see (GetVersion)
--   P.ownItems  item ID -> true: the items of the own catch, for the views (Index.lua OwnItems)
--   P.ownIndex  "<mapID>:<range>" -> { place key -> true }: the keys of the own tables (mine, the own record and
--               the frozen own records), so a map's sum does not walk every own cell (Index.lua OwnIndex). Built on
--               first use, grown by Settle.
--   P.poolData  CatchDB.HasPoolData's answer: nil until read, false until a pool part shows up
--   P.bonusData CatchDB.HasBonusData's answers per key (Views.lua): nil until read; dropped when a part is made
--   P.others, P.frozen: Index.lua
P.version = 0
local lastSeqBump -- GetTime() of the last seq bump
local seqWaiting = false -- a change since the last bump

function CatchDB.GetVersion()
    return P.version
end

---------------------------------------------------------------------------
-- Change stamps (specs/005-catch-catalog, research R3): a stamp per map, moved whenever that map's sums may change,
-- and one for every map. The catalog recomputes only the maps whose stamp moved.
---------------------------------------------------------------------------
local stamps, globalStamp = {}, 0
local stampVersion = 0 -- grows with every bump of any stamp: nothing moved while it stays
local mapCache = {} -- filter key -> { "<kind>|<mapID>" -> { stamp, value } }: the views of QueryMap and QueryCells

local function BumpMap(mapID)
    if mapID then
        stamps[mapID] = (stamps[mapID] or 0) + 1
        stampVersion = stampVersion + 1
    end
end

local function BumpAll()
    globalStamp = globalStamp + 1
    stampVersion = stampVersion + 1
    wipe(mapCache) -- every entry is stale now
end

function CatchDB.MapStamp(mapID)
    return globalStamp .. ":" .. (stamps[mapID] or 0)
end

function CatchDB.GetStampVersion()
    return stampVersion
end

---------------------------------------------------------------------------
-- Places
---------------------------------------------------------------------------
function CatchDB.PlaceKey(mapID, range, cell)
    return mapID .. ":" .. range .. ":" .. cell
end

-- "<mapID>:<range>", the part of a place key the whole-map sums group by.
local function MapRange(mapID, range)
    return mapID .. ":" .. range
end

local function KeyMapRange(key)
    return type(key) == "string" and key:match("^(%d+:%d):")
end

-- The map ID of a place key or a "<mapID>:<range>" prefix.
local function KeyMapID(key)
    return type(key) == "string" and tonumber(key:match("^(%d+):")) or nil
end

local function AddToOwnIndex(key)
    local prefix = KeyMapRange(key)
    if prefix then
        P.ownIndex[prefix] = P.ownIndex[prefix] or {}
        P.ownIndex[prefix][key] = true
    end
end

local function Digit(value)
    return math.max(0, math.min(GRID - 1, math.floor(value * GRID)))
end

-- cell, x, y of the player on map mapID (x, y in 0..1); "x" without a position.
function CatchDB.GetCell(mapID)
    -- A position while fishing in the open world, in cities and caves; nil in instances (V1, seen in game)
    local position = C_Map.GetPlayerMapPosition(mapID, "player")
    local x, y
    if position then
        x, y = position:GetXY()
    end
    if not (x and y) then
        return "x"
    end
    -- At a map's edge the position can be a little outside 0..1; the cell and the position sums stay inside.
    x, y = math.max(0, math.min(1, x)), math.max(0, math.min(1, y))
    return Digit(x) .. Digit(y), x, y
end

-- The column and row (0 .. CatchDB.GRID - 1) of a cell GetCell gave; nil for "x" (no position). Spec 025: the contest
-- map's squares inside a catalog spot.
CatchDB.GRID = GRID
function CatchDB.CellXY(cell)
    local x, y = tonumber(tostring(cell):sub(1, 1)), tonumber(tostring(cell):sub(2, 2))
    if x and y then
        return x, y
    end
    return nil
end

-- Enum.UIMapType: Cosmic 0, World 1, Continent 2, Zone 3; deeper maps count higher.
local MAP_TYPES = Enum and Enum.UIMapType or {}
local CONTINENT, ZONE = MAP_TYPES.Continent or 2, MAP_TYPES.Zone or 3

-- The zone map under the player's point on a continent map, or nil. A cave can report the continent: in the cave
-- before Wailing Caverns the game gives Kalimdor 1414, and C_Map.GetMapInfoAtPosition there gives The Barrens 1413
-- with a position on it (seen 2026-11-08, docs/forever-api.md).
local function ZoneUnder(mapID)
    local _, x, y = CatchDB.GetCell(mapID)
    local info = x and C_Map.GetMapInfoAtPosition(mapID, x, y)
    return info and info.mapType and info.mapType >= ZONE and info.mapID or nil
end

-- mapID, range, cell, x, y of the player now (cell "x" and no x, y without a position), or nil without Fishing
-- or a map. A continent is never a place: a cast there goes to the zone under the point, or nowhere.
function CatchDB.GetCurrentPlace()
    local rank = ns.Skill.Get()
    -- The map the game reports is stable per fishing spot (V2)
    local mapID = C_Map.GetBestMapForUnit("player")
    if not (rank and mapID) then
        return nil
    end
    local info = C_Map.GetMapInfo(mapID)
    local onContinent = info and info.mapType and info.mapType <= CONTINENT
    if onContinent then
        mapID = ZoneUnder(mapID)
        if not mapID then
            return nil
        end
    end
    local cell, x, y = CatchDB.GetCell(mapID)
    if onContinent and not x then
        return nil
    end
    return mapID, CatchDB.RangeOf(rank), cell, x, y
end

-- The game's area ID of the player's subzone (research R3 of specs/011-catch-place-fixes): the lowest area ID whose
-- name is the subzone text the game shows. The map's explored regions miss most subzones, but the names of the
-- game's areas match it: Ratchet 392, Stonebull Lake 223 (seen 2026-11-08, docs/forever-api.md). Principle II: the
-- needle is the client's own text, both names are folded (ns.FoldCase), and only the ID is kept.
-- The area IDs end at 17853 (seen); a walk over all of them costs about 4.5 ms in the game, so it goes on as the job
-- "areas" (ns.Work), once per subzone and session.
P.MAX_AREA_ID, P.AREA_CHUNK = 20000, 2000 -- read through P, so the tests can shorten the walk
local areaByName = {} -- folded subzone text -> area ID, or false when no area has that name
local walk -- { needle, next, waiting = { done, ... } }: the walk in progress, one at a time

function P.ResetAreas()
    areaByName, walk = {}, nil
end

-- AREA_CHUNK area IDs of the walk; true while more are left.
local function WalkStep()
    local current = walk
    local last = math.min(current.next + P.AREA_CHUNK - 1, P.MAX_AREA_ID)
    local found
    for areaID = current.next, last do
        local name = C_Map.GetAreaInfo(areaID)
        -- Folding keeps the byte length: a name of another length cannot match, and is not folded.
        if type(name) == "string" and #name == #current.needle and ns.FoldCase(name) == current.needle then
            found = areaID -- the IDs go up: the first match is the lowest
            break
        end
    end
    if not found and last < P.MAX_AREA_ID then
        current.next = last + 1
        return true
    end
    areaByName[current.needle] = found or false
    walk = nil
    if found then
        for _, done in ipairs(current.waiting) do
            done(found)
        end
    end
    return false
end

-- Calls done(areaID) with the area of the subzone the game shows now: at once when it is known or among the first
-- AREA_CHUNK IDs, else at the end of the walk. Not called without a subzone, without a matching area, or while a walk
-- for another subzone runs.
function CatchDB.LookupArea(done)
    local subzone = GetSubZoneText and GetSubZoneText()
    if ns.IsSecret(subzone) or type(subzone) ~= "string" or subzone == "" then
        return
    end
    local needle = ns.FoldCase(subzone)
    local known = areaByName[needle]
    if known ~= nil then
        if known then
            done(known)
        end
        return
    end
    if walk and ns.Work.IsActive("areas") then -- a walk without its job ended by an error: a new one starts
        if walk.needle == needle then
            table.insert(walk.waiting, done)
        end
        return
    end
    walk = { needle = needle, next = 1, waiting = { done } }
    if WalkStep() then
        ns.Work.Run("areas", WalkStep)
    end
end

-- The game version the data is recorded under.
local function BuildKey()
    local build = GetBuildInfo()
    if type(build) ~= "string" or build == "" then
        return "unknown"
    end
    return build
end

---------------------------------------------------------------------------
-- Records
---------------------------------------------------------------------------
-- The bundled seed (SeedData.lua) as read at runtime; a missing or malformed one counts as empty.
local EMPTY_SEED = { epoch = 0, absorbed = {}, proofs = {}, blocked = {}, resets = {}, cells = {}, pools = {} }

-- Equal { catches, pieces } entries of the seed's items are one table: no code writes into a table of the seed.
-- VERIFY(V132): the game's Lua 5.1 loads SeedData.lua with its shared entries (specs/044-performance/verification.md)
local function Seed()
    local seed = ns.SeedData
    if type(seed) == "table" and type(seed.cells) == "table" then
        return seed
    end
    return EMPTY_SEED
end

local function SeedField(name)
    local value = Seed()[name]
    return type(value) == "table" and value or EMPTY_SEED[name]
end

local function SeedEpoch()
    local epoch = Seed().epoch
    return type(epoch) == "number" and epoch or 0
end
CatchDB.SeedEpoch = SeedEpoch

-- ID -> { [epoch] = seq }: every unit "<id>@<epoch>" the seed holds, and up to which seq.
function CatchDB.SeedAbsorbed()
    return SeedField("absorbed")
end

-- The seq up to which the seed holds unit <id>@<epoch>, or nil when it holds none of it. absorbed: the seed's
-- table by default.
function CatchDB.AbsorbedSeq(id, epoch, absorbed)
    local epochs = (absorbed or SeedField("absorbed"))[id]
    local seq = type(epochs) == "table" and epochs[epoch]
    return type(seq) == "number" and seq or nil
end

-- True when the seed holds this version of the unit whole: next to the seed it would count twice. A newer seq of
-- a unit the seed holds is held only in part: it is kept and passed on, so the next harvest gets the rest, but not
-- counted, since the seed already has its first part.
function CatchDB.IsAbsorbed(id, epoch, seq, absorbed)
    local held = CatchDB.AbsorbedSeq(id, epoch, absorbed)
    return held ~= nil and seq <= held
end

local function IsProof(value)
    return type(value) == "string" and #value == 16 and value:find("^[a-z2-7]+$") ~= nil
end
CatchDB.IsProof = IsProof

-- True when the seed's `blocked` names the contribution ID (the author blocked it, FR-019 of part 3).
function CatchDB.IsBlocked(id)
    return id ~= nil and SeedField("blocked")[id] == true
end

-- The proof of the version of unit <id>@<epoch> the seed holds (its `proofs`), or nil: a newer version of the unit
-- must chain to it (specs/004-public-channel-sync, research.md R9).
function CatchDB.SeedProof(id, epoch)
    local epochs = SeedField("proofs")[id]
    local proof = type(epochs) == "table" and epochs[epoch]
    return IsProof(proof) and proof or nil
end

-- Other players' records are kept under "<id>@<epoch>" (Share.lua), the own one under its ID.
function CatchDB.UnitKey(id, epoch)
    return ("%s@%d"):format(id, epoch)
end

-- The ID and the epoch of a "<id>@<epoch>" key (nil for anything else).
function CatchDB.ParseUnit(unit)
    local id, epoch = unit:match("^(%w+)@(%d+)$")
    return id, tonumber(epoch)
end

function CatchDB.IsOtherKey(key)
    return type(key) == "string" and key:find("@", 1, true) ~= nil
end

-- A game version key as records store it ("1.60.1"); the own record's "unknown" is not one.
function CatchDB.IsBuild(build)
    return type(build) == "string" and build:find("^%d+%.%d+%.%d+$") ~= nil
end

-- True when game version `build` ("1.60.1") is older than `than`; "unknown" (the game gave no version) is older
-- than any version, so a reset of a map leaves it out as the harvest does; false for anything else.
local function OlderBuild(build, than)
    if build == "unknown" then
        return true
    end
    local a1, a2, a3 = tostring(build):match("^(%d+)%.(%d+)%.(%d+)$")
    local b1, b2, b3 = tostring(than):match("^(%d+)%.(%d+)%.(%d+)$")
    if not (a1 and b1) then
        return false
    end
    a1, b1, a2, b2, a3, b3 = tonumber(a1), tonumber(b1), tonumber(a2), tonumber(b2), tonumber(a3), tonumber(b3)
    if a1 ~= b1 then
        return a1 < b1
    elseif a2 ~= b2 then
        return a2 < b2
    end
    return a3 < b3
end

-- The own record of a store (the account's shared data by default), or nil when it is missing or damaged (a seq or
-- epoch that is no count). The login check in Events.lua starts a damaged one over. The exchange reads it too.
function CatchDB.OwnRecord(store)
    store = store or ns.db.shared
    local own = store.records[store.myID]
    if type(own) == "table" and CatchDB.IsCount(own.seq) and CatchDB.IsCount(own.epoch) then -- IsCount: Checks.lua
        return own
    end
end
local OwnRecord = CatchDB.OwnRecord

---------------------------------------------------------------------------
-- The own record's version chain (specs/004-public-channel-sync/data-model.md "The version chain")
---------------------------------------------------------------------------
-- Link `top` is ProofStep(secret) and every lower link the ProofStep of the one above; a record at seq i carries
-- link i as its proof. Only this account knows the links above the newest one it published, so nobody else can
-- make a version a peer takes as newer. The marks (every MARK_STEP-th link) are built in the background.
local CHAIN_LENGTH = 4096 -- the highest seq one chain proves; the record rolls when its seq reaches it
local MARK_STEP = 64 -- a proof is at most MARK_STEP - 1 steps below the next mark
local CHAIN_CHUNK = 4 -- links of the own chain per chunk of a job (about 1.3 ms in the game)
local SECRET_LENGTH = 26 -- base32 characters of a chain's secret (130 bits); never sent, never shown
CatchDB.CHAIN_LENGTH = CHAIN_LENGTH
local markWalk -- { chain, goal, position, link }: the place of the job "marks" between a mark and its goal below
-- The proofs of the next versions, so that a seq bump, in the frame of a catch, looks its proof up: { chain, mark,
-- links = { seq -> its link }, next: the seq the job "proof gap" walks to next }, from the mark above the next version
-- down to that version.
local gap

local function Chain()
    local chain = ns.db.shared.chain
    if type(chain) == "table" and type(chain.secret) == "string" and type(chain.marks) == "table"
        and type(chain.top) == "number" and type(chain.epoch) == "number" then
        return chain
    end
end

-- The chain of the own record's epoch, or nil (none yet, or one left from another epoch).
local function OwnChain(own)
    local chain = own and Chain()
    return chain and chain.epoch == own.epoch and chain or nil
end

-- Random draws, the clocks and the player's GUID through SHA-256: nobody can guess it from outside.
local function NewSecret()
    local parts = {}
    for i = 1, 8 do
        parts[i] = tostring(math.random(0, 2147483646))
    end
    table.insert(parts, tostring(time()))
    table.insert(parts, tostring(GetTime()))
    table.insert(parts, tostring(debugprofilestop and debugprofilestop() or 0))
    table.insert(parts, tostring((UnitGUID("player"))))
    return ns.HexToBase32(ns.SHA256(table.concat(parts, ":")), SECRET_LENGTH)
end

-- The mark a proof of `seq` is walked down from: the lowest one not below it.
local function MarkAbove(seq)
    return math.max(MARK_STEP, math.ceil(seq / MARK_STEP) * MARK_STEP)
end

-- The proof of `seq`, or nil while the mark above it is not built yet.
local function ProofFor(chain, seq)
    if seq > chain.top then
        return nil
    end
    local mark = MarkAbove(seq)
    local link = chain.marks[mark]
    if not link or seq == mark then
        return link
    end
    if gap and gap.chain == chain and gap.mark == mark and gap.links[seq] then
        return gap.links[seq]
    end
    for _ = 1, mark - seq do
        link = ns.ProofStep(link)
    end
    return link
end

local function SetOwnProof()
    local own = OwnRecord()
    local chain = OwnChain(own)
    if chain then
        own.proof = ProofFor(chain, own.seq)
    end
end

-- CHAIN_CHUNK links of the walk from the mark at `mark` down to `goal`; the link there, nil while more are left. A walk
-- of another chain (a roll) or to another goal does not go on: this one starts at its mark.
local function WalkDown(chain, mark, goal)
    if not (markWalk and markWalk.chain == chain and markWalk.goal == goal) then
        markWalk = { chain = chain, goal = goal, position = mark, link = chain.marks[mark] }
    end
    local walk = markWalk
    for _ = 1, math.min(CHAIN_CHUNK, walk.position - goal) do
        walk.position, walk.link = walk.position - 1, ns.ProofStep(walk.link)
    end
    if walk.position == goal then
        markWalk = nil
        return walk.link
    end
end

-- One chunk of the gap below the lowest mark built, saved as a mark at its end, so a build cut short by a logout goes
-- on at the next login. Returns true when every mark is there.
local function BuildMarkStep(chain)
    local marks, mark = chain.marks, chain.top
    if marks[MARK_STEP] then
        return true
    end
    if not marks[mark] then
        marks[mark] = ns.ProofStep(chain.secret)
        return false
    end
    while mark > MARK_STEP and marks[mark - MARK_STEP] do
        mark = mark - MARK_STEP
    end
    local goal = mark - MARK_STEP
    marks[goal] = WalkDown(chain, mark, goal)
    return marks[goal] ~= nil and goal <= MARK_STEP
end

-- The job "proof gap": CHAIN_CHUNK links of the gap, down to the next version.
local function GapStep()
    local own = OwnRecord()
    if not gap or gap.chain ~= OwnChain(own) then
        return false -- a roll: the new chain's marks come first
    end
    for _ = 1, math.min(CHAIN_CHUNK, gap.next - own.seq) do
        gap.links[gap.next] = ns.ProofStep(gap.links[gap.next + 1] or gap.chain.marks[gap.mark])
        gap.next = gap.next - 1
    end
    return gap.next > own.seq
end

-- Prepares the gap of the next version unless it is there: from the bump onto a mark on that is the gap above it.
local function FillGap(chain, own)
    local mark = MarkAbove(own.seq + 1)
    if not chain.marks[mark] then
        return -- the chain's top: no version above it
    end
    if not (gap and gap.chain == chain and gap.mark == mark) then
        gap = { chain = chain, mark = mark, links = {}, next = mark - 1 }
    end
    if gap.next > own.seq and not ns.Work.IsActive("proof gap") then
        ns.Work.Run("proof gap", GapStep)
    end
end

-- The job "marks": the marks, then the own record's proof when it has none (a bump may set it meanwhile). Asks for the
-- chain at every chunk: a roll replaces it.
local function MarksStep()
    local chain = Chain()
    if not chain then
        return false
    end
    if not chain.marks[MARK_STEP] then
        return not BuildMarkStep(chain) or chain.marks[MARK_STEP] ~= nil
    end
    local own = OwnRecord()
    if OwnChain(own) ~= chain or own.seq > chain.top then
        return false
    end
    if not own.proof and not chain.marks[MarkAbove(own.seq)] then
        return false -- a mark missing among the others (damaged data): no proof, the record is not offered
    end
    own.proof = own.proof or WalkDown(chain, MarkAbove(own.seq), own.seq)
    if not own.proof then
        return true
    end
    FillGap(chain, own)
    return false
end

-- Starts what the own chain still needs: its marks and the own record's proof (a logout may come between the two),
-- else the proofs of the next versions.
local function PrepareProofs()
    local own = OwnRecord()
    local chain = OwnChain(own)
    if not chain then
        return
    end
    if chain.marks[MARK_STEP] and own.proof then
        FillGap(chain, own)
    elseif not ns.Work.IsActive("marks") then
        ns.Work.Run("marks", MarksStep)
    end
end

local function NewChain(epoch)
    ns.db.shared.chain = { epoch = epoch, secret = NewSecret(), top = CHAIN_LENGTH, marks = {} }
    PrepareProofs()
end

-- False while the marks are still being built after a roll or a login: the own record is not offered then. For the
-- tests (CatchDB.private).
local function OwnProofReady()
    local own = OwnRecord()
    local chain = OwnChain(own)
    return chain ~= nil and chain.marks[MARK_STEP] ~= nil and own.proof ~= nil
end

-- "seq of top, marks ready" for /okf debug; never the secret.
function CatchDB.ChainState()
    local own = OwnRecord()
    local chain = OwnChain(own)
    if not chain then
        return "none"
    end
    return ("%d of %d, marks %s"):format(own.seq, chain.top, chain.marks[MARK_STEP] and "ready" or "building")
end

local function BumpSeq()
    local own = OwnRecord()
    own.seq = own.seq + 1
    lastSeqBump, seqWaiting = GetTime(), false
    SetOwnProof()
    PrepareProofs()
end

-- True when a record has at least one cell (an empty one is neither kept on a roll nor offered to peers).
function CatchDB.HasCells(record)
    if type(record.builds) ~= "table" then
        return false
    end
    for _, cells in pairs(record.builds) do
        if type(cells) == "table" and next(cells) ~= nil then
            return true
        end
    end
    return false
end

-- The epoch of a new own record: the seed's, and above every epoch of the own ID held, so each unit of the own ID
-- is new (a record may roll more than once between two seeds).
local function NextEpoch(shared)
    local epoch = SeedEpoch()
    for _, record in pairs(shared.records) do
        if type(record) == "table" and record.id == shared.myID and type(record.epoch) == "number" then
            epoch = math.max(epoch, record.epoch + 1)
        end
    end
    return epoch
end

-- Starts a new own record (contracts: data-model.md "Rolling the own record"). The old one, with a seq for all its
-- cells, stays under "<myID>@<epoch>": it never changes again, goes to peers like other players' records and
-- reaches the seed through the author's harvest. Not kept when it is empty or the seed holds it whole. Returns the
-- key it is kept under, or nil.
local function Roll()
    local shared = ns.db.shared
    local old, key = OwnRecord(), nil
    if old and seqWaiting then
        BumpSeq()
    end
    if old and CatchDB.HasCells(old) and not CatchDB.IsAbsorbed(shared.myID, old.epoch, old.seq) then
        local chain = OwnChain(old)
        if not old.proof and chain then
            repeat until BuildMarkStep(chain) -- rare: a roll before the marks were ready; the kept record needs a proof
            SetOwnProof()
        end
        key = CatchDB.UnitKey(shared.myID, old.epoch)
        old.seen = time()
        shared.records[key] = old
    end
    local epoch = NextEpoch(shared)
    shared.records[shared.myID] = { id = shared.myID, epoch = epoch, seq = 0, builds = {} }
    NewChain(epoch)
    P.ownIndex = nil
    return key
end

-- Bumps a seq change that waits for its minute (at logout, and before the record goes to a peer, so it has a
-- seq for all its cells).
function CatchDB.FlushSeq()
    if seqWaiting and ns.db and OwnRecord() then
        BumpSeq()
    end
end

-- countsForSeq: false for a cast under a build the game gave no version for ("unknown"): that build never goes to
-- a peer (Share.lua, Store.ForSending), and a peer refuses a seq above the casts it gets.
local function Changed(countsForSeq)
    P.version = P.version + 1
    if not countsForSeq then
        return
    end
    seqWaiting = true
    if not lastSeqBump or GetTime() - lastSeqBump >= SEQ_INTERVAL then
        BumpSeq()
    end
end

local function Cell(cells, key)
    local cell = cells[key]
    if not cell then
        cell = { c = 0, m = 0, t = 0, i = {} }
        cells[key] = cell
    end
    return cell
end

local function HasPlace(record, key)
    for _, cells in pairs(record.builds) do
        if type(cells) == "table" and cells[key] then
            return true
        end
    end
    return false
end

-- The cells a change goes into (mine and the own record under the current game version) and that version. A place
-- new to an own record of ROLL_PLACES places rolls the record first.
local function TargetCells(key)
    local own = OwnRecord()
    local chain = OwnChain(own)
    -- A seq at the chain's top cannot be bumped again (its proof is the last link): a new record goes on.
    if (not HasPlace(own, key) and CatchDB.CountPlaces(own, ROLL_PLACES) >= ROLL_PLACES)
        or (chain and own.seq >= chain.top) then
        local kept = Roll()
        if kept then
            ns.Fire("SHARED_DATA_CHANGED", { kept })
        end
    end
    local builds = OwnRecord().builds
    local build = BuildKey()
    builds[build] = builds[build] or {}
    return { Cell(ns.db.shared.mine, key), Cell(builds[build], key) }, build
end

-- Item ID -> pieces of one catch, each capped at MAX_PIECES. With the sorted catch (Luremaster.Sort, spec 028) the
-- talent's slots are left out and the base slot counts at its base pieces: the shared numbers hold the base and the
-- camp's extras only (research P8); the fished quest items count as before.
local function CatchItems(items, sorted)
    local pieces = {}
    for i, item in ipairs(items) do
        local itemID = item.itemID
        local count = math.max(1, item.quantity or 1)
        if sorted and sorted.base[i] then
            count = sorted.base[i]
        elseif sorted and sorted.talent[i] then
            count = nil
        end
        if itemID and count then
            pieces[itemID] = math.min(MAX_PIECES, (pieces[itemID] or 0) + count)
        end
    end
    return pieces
end

-- The talent's part of one catch for Settle, or nil when the cast could not have had a proc (spec 028 FR-011, FR-012):
-- { rank, items = { [itemID] = { extra catches, pieces } } }. A later slot is an extra catch of its item, a merge only
-- pieces; pieces are capped at MAX_PIECES per item.
local function TalentItems(items, sorted)
    if not (sorted and ns.Luremaster.CouldProc(sorted.state)) then
        return nil
    end
    local talent = { rank = sorted.state.rank, items = {} }
    for i, pieces in pairs(sorted.talent) do
        local itemID = items[i] and items[i].itemID
        if itemID then
            local entry = talent.items[itemID] or { 0, 0 }
            if not sorted.base[i] and entry[1] == 0 then
                entry[1] = 1
            end
            entry[2] = math.min(MAX_PIECES, entry[2] + pieces)
            talent.items[itemID] = entry
        end
    end
    return talent
end

local function AddItems(target, pieces)
    for itemID, count in pairs(pieces) do
        local entry = target.i[itemID]
        if not entry then
            entry = { 0, 0 }
            target.i[itemID] = entry
        end
        entry[1] = entry[1] + 1
        entry[2] = entry[2] + count
    end
end

-- Adds a cell's counts (c, m, u and items { catches, pieces }) into target, times factor (1 when nil; -1 takes them
-- off): the views' sums, a bonus filter's reduced cell, the check of a cell's bonus parts. Never a saved cell: the
-- target always gets u (0 when no cut cast), which Settle writes only once above 0.
local function AddCounts(target, cell, factor)
    factor = factor or 1
    target.c = target.c + (tonumber(cell.c) or 0) * factor
    target.m = target.m + (tonumber(cell.m) or 0) * factor
    -- The casts cut short among the misses (spec 032); a cell or a target without them reads 0.
    target.u = (target.u or 0) + (tonumber(cell.u) or 0) * factor
    if type(cell.i) == "table" then
        for itemID, entry in pairs(cell.i) do
            if type(entry) == "table" then
                local total = target.i[itemID] or { 0, 0 }
                total[1] = total[1] + (tonumber(entry[1]) or 0) * factor
                total[2] = total[2] + (tonumber(entry[2]) or 0) * factor
                target.i[itemID] = total
            end
        end
    end
end

-- A camp bonus part's key in a cell's q (spec 020, research R4): the mask as a string, "1" to "255" without a leading
-- zero; PartMask reads one back (nil for a key that is not a mask). The writer, the check and the views use these.
local function PartKey(mask)
    return tostring(mask)
end

local function PartMask(key)
    if type(key) ~= "string" or not key:find("^[1-9]%d*$") then
        return nil
    end
    local mask = tonumber(key)
    return mask <= 255 and mask or nil
end

-- The bonus part of a cell for a mask, made on first use.
local function BonusPart(cell, mask)
    local key = PartKey(mask)
    cell.q = cell.q or {}
    local part = cell.q[key]
    if not part then
        part = { c = 0, m = 0, i = {} }
        cell.q[key] = part
        P.bonusData = nil -- CatchDB.HasBonusData may change its answer
    end
    return part
end

-- The pool part of a cell (spec 040, data-model.md): p = { c, m, u, i }, made on first use. Inclusive like q (already
-- in c, m, u, i); a cast may be in both a bonus part and p (the views read them apart).
-- A part of an older build (catches without m) stays one: it takes the catch, never a miss (its misses are not
-- known, and an m from now on would read as all of them; the views show no miss rate for it, research R17).
local function PoolPart(cell, caught)
    if type(cell.p) ~= "table" then
        cell.p = { c = 0, m = 0, i = {} }
    end
    local old = cell.p.m == nil and (tonumber(cell.p.c) or 0) > 0
    if old and not caught then
        return nil
    end
    cell.p.c, cell.p.i = cell.p.c or 0, cell.p.i or {}
    if not old then
        cell.p.m = cell.p.m or 0
    end
    P.poolData = true -- CatchDB.HasPoolData answers yes from now on
    return cell.p
end

-- The talent's part of a cell for a rank (spec 028, data-model.md): l["<rank>"] = { c, i }, made on first use.
-- Exclusive of c, i and q: the talent's pieces are only here.
local function TalentPart(cell, rank)
    local key = tostring(rank)
    cell.l = cell.l or {}
    local part = cell.l[key]
    if not part then
        part = { c = 0, i = {} }
        cell.l[key] = part
        P.talentData = nil -- CatchDB.HasTalentData may change its answer
    end
    return part
end

-- Adds a settled cast (caught: item ID -> pieces, or nil for a miss) to both tables. A cast with a camp bonus mask
-- (cast.mask > 0, from Camp.CastMask) also adds to the part of that mask: parts are inclusive (already in c, m, i)
-- and disjoint (a cast is in one part only), spec 020.
-- A pool cast (Pools.IsPoolCast, spec 040: judged by Pools/Judge.lua, asked here, never sent) also adds to the pool
-- part p of both tables, as a bonus part: c and i, or m and u.
-- cut (spec 032): the miss was a cast cut short (Catch.IsCut): it is written as a miss (m, t, position, subzone) and
-- counted in u of the cell and of its bonus part (u <= m, inclusive like q; written only once above 0).
-- An item new to the account's own catch fires ITEM_FIRST_CAUGHT(itemID, castID) once the cast is written (spec 023);
-- the own items are read before the write, so the first catch is seen even before any view built them.
-- talent (spec 028): the catch's talent part from TalentItems, written into l[rank] of both tables (a caught cast
-- that could have had a proc); its items count as the own catch's too (a trophy that came as an extra). The talent's
-- slots of a cast whose state was not known are recorded nowhere (FR-012), so they are not the own catch's either:
-- the limit of spec 023 research R3 for a catch the database does not record; the item counts when caught again.
-- The own record's pool knowledge k (spec 040): written at a settled cast when Pools.Stamp() moved since the last write
-- to that record (the learning and the own points change only at a settled cast, so the change rides on its seq).
local knowledgeWritten = {} -- { record, stamp }

local function WriteKnowledge()
    if not ns.Pools then
        return -- Pools/ is new in 040: loaded only after a game restart
    end
    local own, stamp = OwnRecord(), ns.Pools.Stamp()
    if own and (knowledgeWritten.record ~= own or knowledgeWritten.stamp ~= stamp) then
        own.k = ns.Pools.OwnKnowledge()
        knowledgeWritten = { record = own, stamp = stamp }
    end
end

-- The own record's problem report r (spec 041, research R2): written at a settled cast when the record or the report
-- changed since the last write to that record (a roll starts the new record without it; its next settled cast writes
-- it there), so the change rides on that cast's seq; nil removes it. Only while CatchDB/Report.lua is loaded (new in
-- 041: loaded only after a game restart). A failing build is recorded (ns.Safe) and keeps the old report.
local reportWritten = {} -- { record, signature, inputs }

-- The report's content in a fixed order, to tell a changed report from the same one built again.
local function ReportSignature(r)
    if not r then
        return ""
    end
    local parts = { tostring(r.v), tostring(r.a), table.concat(r.u or {}, ",") }
    for _, entry in ipairs(r.e or {}) do
        table.insert(parts, table.concat({ entry.x, entry.m, table.concat(entry.s or {}, ","), entry.n }, "\1"))
    end
    return table.concat(parts, "\2")
end

-- Built again only when one of its inputs changed: the record, the error log, the unanswered auction items.
local function WriteReport()
    local build, own = P.BuildReport, OwnRecord()
    if not build or not own then
        return
    end
    local inputs = ns.ErrorsVersion() .. ":" .. table.concat(ns.Auction.UnansweredItems(), ",")
    if reportWritten.record == own and reportWritten.inputs == inputs then
        return
    end
    local ok, report = ns.Safe("CatchDB.WriteReport", build)
    if not ok then
        return
    end
    local signature = ReportSignature(report)
    if reportWritten.record ~= own or reportWritten.signature ~= signature then
        own.r = report
        reportWritten = { record = own, signature = signature }
    end
    reportWritten.inputs = inputs
end

local function Settle(cast, caught, castID, talent, cut)
    local own = caught and P.OwnItems()
    local seconds = math.max(1, math.floor((cast.stop or GetTime()) - cast.start + 0.5))
    local cells, build = TargetCells(cast.key)
    local pool = ns.Pools ~= nil and ns.Pools.IsPoolCast(castID)
    for _, cell in ipairs(cells) do
        cell.t = cell.t + seconds
        if cast.x then
            cell.px = (cell.px or 0) + math.floor(cast.x * 1000 + 0.5)
            cell.py = (cell.py or 0) + math.floor(cast.y * 1000 + 0.5)
            if cast.area and (cell.a == nil or cell.a[cast.area] or ns.CountKeys(cell.a) < MAX_AREAS) then
                cell.a = cell.a or {}
                cell.a[cast.area] = (cell.a[cast.area] or 0) + 1
            end
        end
        local targets = { cell, (cast.mask or 0) > 0 and BonusPart(cell, cast.mask) or nil }
        local part = pool and PoolPart(cell, caught)
        if part then
            table.insert(targets, part) -- after a nil bonus slot ipairs would stop: insert, never index 3
        end
        for _, target in ipairs(targets) do
            if caught then
                target.c = target.c + 1
                AddItems(target, caught)
            else
                target.m = target.m + 1
                if cut then
                    target.u = (target.u or 0) + 1
                end
            end
        end
        if caught and talent then
            local part = TalentPart(cell, talent.rank)
            part.c = part.c + 1
            for itemID, extra in pairs(talent.items) do
                local entry = part.i[itemID] or { 0, 0 }
                entry[1] = entry[1] + extra[1]
                entry[2] = entry[2] + extra[2]
                part.i[itemID] = entry
            end
        end
    end
    local first = {}
    for _, list in ipairs({ caught or {}, talent and talent.items or {} }) do
        for itemID in pairs(list) do
            if not own[itemID] then
                own[itemID] = true
                table.insert(first, itemID)
            end
        end
    end
    if #first > 0 then
        -- An item new to the own catch may now show on other maps too (BuildView's rule for new items).
        BumpAll()
        table.sort(first)
    end
    if P.ownIndex then
        AddToOwnIndex(cast.key)
    end
    BumpMap(KeyMapID(cast.key))
    WriteKnowledge()
    WriteReport()
    Changed(CatchDB.IsBuild(build))
    for _, itemID in ipairs(first) do
        ns.Fire("ITEM_FIRST_CAUGHT", itemID, castID)
    end
end

-- Shared with the other CatchDB/*.lua files through CatchDB.private; the names a later file re-binds are never
-- reassigned here. The reassigned state lives on P itself (P.version, P.ownItems, P.ownIndex, P.poolData, P.others,
-- P.frozen).
P.MAX_PIECES, P.MAX_AREAS, P.mapCache = MAX_PIECES, MAX_AREAS, mapCache
P.BumpMap, P.BumpAll, P.MapRange, P.KeyMapRange, P.KeyMapID = BumpMap, BumpAll, MapRange, KeyMapRange, KeyMapID
P.AddToOwnIndex, P.BuildKey, P.Seed, P.SeedField, P.OlderBuild = AddToOwnIndex, BuildKey, Seed, SeedField, OlderBuild
P.OwnRecord, P.OwnChain, P.PrepareProofs, P.NewChain, P.Roll = OwnRecord, OwnChain, PrepareProofs, NewChain, Roll
P.CatchItems, P.Settle, P.OwnProofReady, P.BumpSeq = CatchItems, Settle, OwnProofReady, BumpSeq
P.TalentItems, P.TalentPart = TalentItems, TalentPart
P.AddCounts, P.PartKey, P.PartMask = AddCounts, PartKey, PartMask
