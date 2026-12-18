-- CatchDB/Checks.lua: the checks of other players' records before they are stored or passed on (counts, items,
-- areas, the version chain). Pure functions over a record; nothing here keeps state.
local _, ns = ...
local CatchDB = ns.CatchDB
local P = CatchDB.private
local MAX_PIECES, MAX_AREAS = P.MAX_PIECES, P.MAX_AREAS
local ID_LENGTH, CHAIN_LENGTH = CatchDB.ID_LENGTH, CatchDB.CHAIN_LENGTH
local IsProof = CatchDB.IsProof

---------------------------------------------------------------------------
-- Checking other players' records
---------------------------------------------------------------------------
local MAX_RECORD_PLACES = 1000 -- distinct places of one received record
local MAX_COUNT = 1e12 -- any count above this is garbage (and keeps math.huge out)

local function IsCount(value)
    return type(value) == "number" and value >= 0 and value <= MAX_COUNT and value == math.floor(value)
end
CatchDB.IsCount = IsCount

-- Distinct places over all builds of a record (a place fished before and after a patch is one), as
-- CheckRecord and the harvest count them: the unit of the place limits. limit (optional): counting stops above
-- it, so a huge record costs no more than limit + 1 places.
function CatchDB.CountPlaces(record, limit)
    local seen, count = {}, 0
    if type(record) == "table" and type(record.builds) == "table" then
        -- One game version (almost every record): no place can repeat, so no set is needed.
        local multi = next(record.builds, (next(record.builds))) ~= nil
        for _, cells in pairs(record.builds) do
            if type(cells) == "table" then
                for key in pairs(cells) do
                    if not (multi and seen[key]) then
                        seen[key], count = multi or nil, count + 1
                        if limit and count > limit then
                            return count
                        end
                    end
                end
            end
        end
    end
    return count
end

local MAX_ITEM_ID = 2147483647 -- item IDs are 32-bit; an item the client does not know yet is no fault (FR-017a)

-- minus (optional): checked items to take off each entry first, as a pool part off its cell (open water).
local function CheckItems(items, catches, minus)
    if items == nil then
        return true
    end
    if type(items) ~= "table" then
        return false, "items are not a table"
    end
    for itemID, entry in pairs(items) do
        if not (IsCount(itemID) and itemID > 0 and itemID <= MAX_ITEM_ID) then
            return false, "item ID " .. tostring(itemID) .. " is not a positive 32-bit number"
        end
        local withItem, pieces = type(entry) == "table" and entry[1], type(entry) == "table" and entry[2]
        local taken = minus and minus[itemID]
        if taken and IsCount(withItem) and IsCount(pieces) then
            withItem, pieces = withItem - taken[1], pieces - taken[2]
        end
        if not (IsCount(withItem) and IsCount(pieces)) or withItem > catches or pieces < withItem
            or pieces > MAX_PIECES * withItem then
            return false, "item " .. itemID .. " has impossible counts"
        end
    end
    return true
end

-- The subzone counts a of a cell (data-model.md of specs/005-catch-catalog): absent or a table of at most 8
-- entries; every key is a whole number from 1 to 2,147,483,647; every count is a count, and their sum is at most
-- c + m.
local MAX_AREA_ID = 2147483647

local function CheckAreas(areas, casts)
    if areas == nil then
        return true
    end
    if type(areas) ~= "table" then
        return false, "the areas are not a table"
    end
    local count, total = 0, 0
    for areaID, n in pairs(areas) do
        count = count + 1
        if count > MAX_AREAS then
            return false, "more than " .. MAX_AREAS .. " areas"
        end
        if not (IsCount(areaID) and areaID >= 1 and areaID <= MAX_AREA_ID) then
            return false, "area ID " .. tostring(areaID) .. " is not a positive 32-bit number"
        end
        if not IsCount(n) then
            return false, "area " .. areaID .. " has no count"
        end
        total = total + n
    end
    if total > casts then
        return false, "more casts in areas than in the cell"
    end
    return true
end

-- The bonus parts q of a cell (specs/020-camp-buffs data-model.md "Validation"): at most MAX_BONUS_PARTS parts,
-- each keyed by a mask's decimal text (1 to 255, no leading zero), with counts and items of its own; together within
-- the cell's totals, every item in the cell, and the rest (the cell minus the parts) holding the item rules. A mask
-- with bits this version does not know is valid (FR-012). 8 parts hold every mask of three bonuses.
local MAX_BONUS_PARTS = 8

local function CheckBonusParts(cell)
    local q = cell.q
    if q == nil then
        return true
    end
    if type(q) ~= "table" then
        return false, "the bonus parts are not a table"
    end
    if ns.CountKeys(q) > MAX_BONUS_PARTS then
        return false, "too many bonus parts"
    end
    local sum = { c = 0, m = 0, u = 0, i = {} } -- every part together
    for key, part in pairs(q) do
        if not P.PartMask(key) then
            return false, "bonus part " .. tostring(key) .. ": not a mask"
        end
        if type(part) ~= "table" or not (IsCount(part.c) and IsCount(part.m)) then
            return false, "bonus part " .. key .. ": not a part"
        end
        -- The part's casts cut short (spec 032): a count within its misses.
        if part.u ~= nil and not (IsCount(part.u) and part.u <= part.m) then
            return false, "bonus part " .. key .. ": the cut casts do not fit"
        end
        local ok, reason = CheckItems(part.i, part.c)
        if not ok then
            return false, "bonus part " .. key .. ": " .. reason
        end
        P.AddCounts(sum, part)
    end
    if sum.c > cell.c or sum.m > cell.m then
        return false, "the bonus parts do not fit the totals"
    end
    -- The cut casts (spec 032): the parts' within the cell's, the rest's within the rest's misses.
    local cut = cell.u or 0
    if sum.u > cut then
        return false, "the bonus parts' cut casts do not fit the totals"
    end
    if cut - sum.u > cell.m - sum.m then
        return false, "no bonus: the cut casts do not fit"
    end
    for itemID in pairs(sum.i) do
        if not (cell.i and cell.i[itemID]) then
            return false, "no bonus: item " .. itemID .. " has impossible counts"
        end
    end
    local ok, reason = CheckItems(cell.i, cell.c - sum.c, sum.i)
    if not ok then
        return false, "no bonus: " .. reason
    end
    return true
end

-- The talent part l of a cell (specs/028-luremaster data-model.md "Validation", research P9): absent, or a table keyed
-- "1" or "2" (the Luremaster ranks: a talent has no hidden ranks, so another key is a fault); each rank a count c of
-- catches within the cell's, and items whose extra catches fit c, with at least as many pieces as catches, at least
-- one, and at most MAX_PIECES per catch of the rank (a merge adds pieces without a catch).
local TALENT_RANKS = { ["1"] = true, ["2"] = true }

local function CheckTalent(cell)
    local l = cell.l
    if l == nil then
        return true
    end
    if type(l) ~= "table" then
        return false, "the talent part is not a table"
    end
    local ranked = 0 -- every catch counts in one rank at most
    for key, part in pairs(l) do
        if not TALENT_RANKS[key] then
            return false, "talent part " .. tostring(key) .. ": not a rank"
        end
        if type(part) ~= "table" or not IsCount(part.c) then
            return false, "talent part " .. key .. ": not a part"
        end
        ranked = ranked + part.c
        if part.c > cell.c or ranked > cell.c then
            return false, "talent part " .. key .. ": more catches than the cell"
        end
        if part.i ~= nil and type(part.i) ~= "table" then
            return false, "talent part " .. key .. ": items are not a table"
        end
        for itemID, entry in pairs(part.i or {}) do
            if not (IsCount(itemID) and itemID > 0 and itemID <= MAX_ITEM_ID) then
                return false, "talent part " .. key .. ": item ID " .. tostring(itemID)
                    .. " is not a positive 32-bit number"
            end
            local extra, pieces = type(entry) == "table" and entry[1], type(entry) == "table" and entry[2]
            if not (IsCount(extra) and IsCount(pieces)) or extra > part.c or pieces < extra or pieces < 1
                or pieces > MAX_PIECES * part.c then
                return false, "talent part " .. key .. ": item " .. itemID .. " has impossible counts"
            end
        end
    end
    return true
end

local POSITION_FIELDS = { "px", "py" }

local function CheckCell(cell)
    if type(cell) ~= "table" or not (IsCount(cell.c) and IsCount(cell.m) and IsCount(cell.t)) then
        return false, "not a cell"
    end
    local casts = cell.c + cell.m
    if casts > cell.t then
        return false, "more casts than seconds of casting"
    end
    -- The casts cut short (spec 032): a count within the misses (inclusive in m), absent when none.
    if cell.u ~= nil and not (IsCount(cell.u) and cell.u <= cell.m) then
        return false, "the cut casts do not fit the misses"
    end
    if (cell.px == nil) ~= (cell.py == nil) then
        return false, "px and py come together"
    end
    for _, name in ipairs(POSITION_FIELDS) do
        if cell[name] ~= nil and not (IsCount(cell[name]) and cell[name] <= 1000 * casts) then
            return false, name .. " is out of range"
        end
    end
    local ok, reason = CheckItems(cell.i, cell.c)
    if not ok then
        return false, reason
    end
    ok, reason = CheckAreas(cell.a, casts)
    if not ok then
        return false, reason
    end
    if cell.p ~= nil then
        if type(cell.p) ~= "table" or not IsCount(cell.p.c) or cell.p.c > cell.c then
            return false, "the pool part does not fit the totals"
        end
        -- Its misses and cut casts (spec 040, data-model.md): m within the cell's (absent in a part of an older
        -- build), u within the part's misses and the cell's cut casts, and open water's cut casts within its misses.
        local poolMisses, poolCut = cell.p.m, cell.p.u
        if poolMisses ~= nil and not (IsCount(poolMisses) and poolMisses <= cell.m) then
            return false, "the pool part's misses do not fit the totals"
        end
        if poolCut ~= nil and not (IsCount(poolCut) and poolCut <= (poolMisses or 0) and poolCut <= (cell.u or 0)) then
            return false, "the pool part's cut casts do not fit its misses"
        end
        -- Open water's cut casts within its misses, an absent p.u counting as 0 (an older part has neither m nor u).
        if poolMisses ~= nil and (cell.u or 0) - (poolCut or 0) > cell.m - poolMisses then
            return false, "the pool part's cut casts do not fit its misses"
        end
        ok, reason = CheckItems(cell.p.i, cell.p.c)
        if not ok then
            return false, reason
        end
        -- The pool part is counted in the cell too: open water, the rest (i - p.i out of c - p.c), must hold the
        -- same rules, so no count of it goes below 0 and no chance above 1.
        for itemID in pairs(cell.p.i or {}) do
            if not (cell.i and cell.i[itemID]) then
                return false, "open water: item " .. itemID .. " has impossible counts"
            end
        end
        ok, reason = CheckItems(cell.i, cell.c - cell.p.c, cell.p.i)
        if not ok then
            return false, "open water: " .. reason
        end
    end
    ok, reason = CheckTalent(cell)
    if not ok then
        return false, reason
    end
    return CheckBonusParts(cell)
end

---------------------------------------------------------------------------
-- The pool knowledge k (spec 040, data-model "The record's knowledge k")
---------------------------------------------------------------------------
local MAX_MAP_ID = 2147483647

-- True for a list (keys 1..n only).
local function IsList(value)
    if type(value) ~= "table" then
        return false
    end
    local count = 0
    for key in pairs(value) do
        count = count + 1
        if type(key) ~= "number" or key < 1 or key ~= math.floor(key) then
            return false
        end
    end
    return count == #value
end

local function IsWhole(value, low, high)
    return type(value) == "number" and value >= low and value <= high and value == math.floor(value)
end

-- A list of at least one object ID, whole numbers (an ID this version does not know, and more IDs than it keeps, are
-- valid here: CleanRecord drops them).
local function IsIDs(ids)
    if not (IsList(ids) and #ids >= 1) then
        return false
    end
    for _, id in ipairs(ids) do
        if not IsWhole(id, 1, MAX_MAP_ID) then
            return false
        end
    end
    return true
end

-- True, or false and the reason, for a record's k: absent, or n and s lists and each entry of the right shape. Only
-- the shape refuses the record: what a later version may widen (a locale, a longer name, more entries, IDs or
-- visits than this version keeps) passes here, and Share.CleanKnowledge drops or cuts it, as an unknown object ID.
local function CheckKnowledge(k)
    if k == nil then
        return true
    end
    if not (ns.Pools and ns.GameData.Pools) then
        return true -- before a game restart after the update: Share.CleanKnowledge drops k, the record is kept
    end
    if type(k) ~= "table" then
        return false, "the pool knowledge is not a table"
    end
    local names, points = k.n or {}, k.s or {}
    if not (IsList(names) and IsList(points)) then
        return false, "the pool knowledge's lists are not lists"
    end
    for _, entry in ipairs(names) do
        if type(entry) ~= "table" or type(entry.l) ~= "string" or type(entry.t) ~= "string" or not IsIDs(entry.i)
            or not IsWhole(entry.v, 1, math.huge) then
            return false, "a pool name breaks the rules"
        end
    end
    for _, entry in ipairs(points) do
        if type(entry) ~= "table" or not IsWhole(entry.m, 1, MAX_MAP_ID) or not IsWhole(entry.x, 0, 10000)
            or not IsWhole(entry.y, 0, 10000) or not IsIDs(entry.i) or not IsWhole(entry.v, 1, math.huge) then
            return false, "a pool point breaks the rules"
        end
    end
    return true
end
P.CheckKnowledge = CheckKnowledge -- for the tests

-- Casting per seq step (specs/004-public-channel-sync, research.md R9): the seq is bumped at most once a minute, on
-- the first settled cast after it, so one step holds at most a minute plus two casts of casting. A record never holds
-- more than STEP_SECONDS per step of its seq, whoever sends it: a copy made up at a seq its owner published can add
-- only that much, and the limit needs no other version, so no copy can block the owner's next one.
-- A fishing cast lasts 30 s in Forever (UnitChannelInfo, V26, seen in game), so no honest step reaches STEP_SECONDS
local STEP_SECONDS = 180
P.STEP_SECONDS = STEP_SECONDS -- for the tests
P.CheckCell = CheckCell -- for the tests: the bundled seed's cells pass it (spec 032)

-- True, or false and the reason, for a record received from another player (the store refuses the own ID). An item
-- this client does not know is accepted: WoW Forever reveals some items only when they are found (FR-017a).
-- Mirrors checkRecord / checkCell in tools/harvest.mjs, so what a client accepts the next seed accepts too, but
-- rejects the whole record on any bad cell: a peer's data is refused, not cleaned up. No side effects.
function CatchDB.CheckRecord(record)
    if type(record) ~= "table" then
        return false, "not a table"
    end
    local id = record.id
    if type(id) ~= "string" or #id ~= ID_LENGTH or not id:find("^[a-z2-7]+$") then
        return false, "the ID is not 8 base32 characters"
    end
    if not (IsCount(record.epoch) and IsCount(record.seq)) then
        return false, "epoch or seq is not a count"
    end
    if not IsProof(record.proof) then
        return false, "the proof is not 16 base32 characters"
    end
    if type(record.builds) ~= "table" then
        return false, "no builds"
    end
    if CatchDB.CountPlaces(record, MAX_RECORD_PLACES) > MAX_RECORD_PLACES then
        return false, "more than " .. MAX_RECORD_PLACES .. " places"
    end
    local knowledgeOK, knowledgeReason = CheckKnowledge(record.k) -- spec 040
    if not knowledgeOK then
        return false, knowledgeReason
    end
    local casts, seconds = 0, 0
    for build, cells in pairs(record.builds) do
        if not CatchDB.IsBuild(build) or type(cells) ~= "table" then
            return false, "build " .. tostring(build) .. " is not a game version"
        end
        for key, cell in pairs(cells) do
            if type(key) ~= "string" or not (key:find("^%d+:[0-4]:%d%d$") or key:find("^%d+:[0-4]:x$")) then
                return false, "place key " .. tostring(key) .. " is not <mapID>:<range>:<cell>"
            end
            local ok, reason = CheckCell(cell)
            if not ok then
                return false, key .. ": " .. reason
            end
            casts, seconds = casts + cell.c + cell.m, seconds + cell.t
        end
    end
    -- The seq grows only after a settled cast, so it is never above the casts; a higher one is made up (it would
    -- make the owner's real updates look older everywhere).
    if record.seq > casts then
        return false, "seq " .. record.seq .. " is above the record's " .. casts .. " casts"
    end
    if seconds > STEP_SECONDS * record.seq then
        return false, "more casting than " .. record.seq .. " version steps allow"
    end
    return true
end

---------------------------------------------------------------------------
-- Newer versions (specs/004-public-channel-sync, research.md R9)
---------------------------------------------------------------------------
-- Checks that a newer version of a unit continues the version held (the stored record, or { seq, proof } of the
-- seed's absorbed version): its proof, stepped down to the held seq, must be the held proof, which only the owner
-- can make. Walks at most `steps` links per call (all when nil) and returns "ok", "invalid" and the reason, or "more"
-- and the state to pass to the next call. The incoming record passed CheckRecord (and so the casting limit).
function CatchDB.CheckVersion(held, incoming, steps, state)
    if not state then
        if incoming.seq <= held.seq then
            return "invalid", "not newer than the version held"
        end
        if incoming.seq - held.seq > CHAIN_LENGTH then
            return "invalid", "a jump over a whole chain"
        end
        state = { link = incoming.proof, left = incoming.seq - held.seq }
    end
    for _ = 1, math.min(steps or state.left, state.left) do
        state.link = ns.ProofStep(state.link)
        state.left = state.left - 1
    end
    if state.left > 0 then
        return "more", state
    end
    if state.link ~= held.proof then
        return "invalid", "the proof does not continue the version held"
    end
    return "ok"
end
