-- CatchDB/Index.lua: the indexes the views read (CatchDB/Views.lua), kept up by CatchDB/Events.lua: the seed's keys
-- per "<mapID>:<range>", every cell of the other players' records, the own records a roll froze, the places and the
-- items of the own catch. Part of the module ns.CatchDB (CatchDB.private).
local _, ns = ...
local CatchDB = ns.CatchDB
local P = CatchDB.private
local KeyMapRange, KeyMapID, AddToOwnIndex, Seed = P.KeyMapRange, P.KeyMapID, P.AddToOwnIndex, P.Seed
-- P.others: { byKey = { place -> { entry -> true } }, byPrefix = { prefix -> { entry -> true } }, byRecord, imported
-- (the same three sets of the imported records), at = { prefix -> an entry's at }, walk = { keys, at } until it is
-- built }
-- P.frozen: the frozen own records; P.ownIndex: the places of the own catch; P.ownItems: its items

local INDEX_JOB, INDEX_CHUNK = "others index", 25 -- the job that builds P.others, stored records per chunk

-- The seed's keys per "<mapID>:<range>", built once per seed (the seed is large and never changes in place).
local seedIndex, indexedSeed

local function SeedIndex(cells)
    if indexedSeed ~= cells then
        seedIndex, indexedSeed = {}, cells
        for key in pairs(cells) do
            local prefix = KeyMapRange(key)
            if prefix then
                seedIndex[prefix] = seedIndex[prefix] or {}
                table.insert(seedIndex[prefix], key)
            end
        end
    end
    return seedIndex
end

-- Every cell of the other players' records (Share.lua) as an entry { cell, place, src, at }, in sets by place key and
-- by "<mapID>:<range>": one index for all of them, so a query does not walk every record. src = { id, build, other =
-- true } is one table for the entries of a record's build, at = { prefix, mapID, range } one for those of a prefix:
-- four fields an entry, since there are thousands (spec 044, research R4). Built by a job
-- after the login, or whole by the first query that comes before its end; SHARED_DATA_CHANGED with the changed keys
-- updates only those records, without the keys the index is dropped; an own catch leaves it alone.

local function AddToSet(sets, name, entry)
    sets[name] = sets[name] or {}
    sets[name][entry] = true
end

-- Which records under "<id>@<epoch>" count: "own" for one the own record left on a roll (Sources counts those
-- with sharing off too), "other" for another player's, nil for a unit the seed holds in part (its first part is in
-- the seed; the store deletes those it holds whole) or anything malformed.
local function CountedUnit(key, record)
    if CatchDB.IsOtherKey(key) and type(record) == "table" and type(record.builds) == "table"
        and not CatchDB.AbsorbedSeq(record.id, record.epoch) then
        return record.id == ns.db.shared.myID and "own" or "other"
    end
end

local function IndexRecord(key)
    local record = ns.db.shared.records[key]
    if CountedUnit(key, record) ~= "other" then
        return
    end
    -- An imported record (ShareTransfer.lua) is filed in the imported sets too: they count with sharing off.
    local sets = { P.others }
    if ns.Share.IsImported(key) then
        table.insert(sets, P.others.imported)
    end
    local entries = {}
    for build, cells in pairs(record.builds) do
        local src = { id = record.id, build = build, other = true }
        for place, cell in pairs(type(cells) == "table" and cells or {}) do
            local prefix = KeyMapRange(place)
            if prefix then
                local at = P.others.at[prefix]
                if not at then
                    at = { prefix = prefix, mapID = KeyMapID(prefix), range = tonumber(prefix:match(":(%d)$")) }
                    P.others.at[prefix] = at
                end
                local entry = { cell = cell, place = place, src = src, at = at }
                for _, set in ipairs(sets) do
                    AddToSet(set.byKey, place, entry)
                    AddToSet(set.byPrefix, prefix, entry)
                end
                table.insert(entries, entry)
            end
        end
    end
    for _, set in ipairs(sets) do
        set.byRecord[key] = entries
    end
end

local function RemoveFromSet(sets, name, entry)
    local set = sets[name]
    set[entry] = nil
    if next(set) == nil then
        sets[name] = nil
    end
end

local function UnindexRecord(key)
    for _, set in ipairs({ P.others, P.others.imported }) do
        for _, entry in ipairs(set.byRecord[key] or {}) do
            RemoveFromSet(set.byKey, entry.place, entry)
            RemoveFromSet(set.byPrefix, entry.at.prefix, entry)
        end
        set.byRecord[key] = nil
    end
end

-- The own records frozen by a roll that the seed does not hold yet: they count like the live one.

local function Frozen()
    if not P.frozen then
        P.frozen = {}
        for key, record in pairs(ns.db.shared.records) do
            if CountedUnit(key, record) == "own" then
                table.insert(P.frozen, record)
            end
        end
    end
    return P.frozen
end

-- One chunk of the build; true while more records are left. The walk is part of the index it fills, so an index
-- dropped meanwhile (P.others = nil) starts over with a new one.
local function IndexChunk()
    if not P.others then
        P.others = { byKey = {}, byPrefix = {}, byRecord = {}, at = {},
            imported = { byKey = {}, byPrefix = {}, byRecord = {} }, walk = { keys = {}, at = 0 } }
        for key in pairs(ns.db.shared.records) do
            table.insert(P.others.walk.keys, key)
        end
    end
    local others = P.others
    local walk = others.walk
    if not walk then
        return false
    end
    for _ = 1, INDEX_CHUNK do
        walk.at = walk.at + 1 -- before the record: one that raises an error is not met again
        local key = walk.keys[walk.at]
        if key and not others.byRecord[key] then -- a change may have brought it already
            IndexRecord(key)
        end
    end
    if walk.at < #walk.keys then
        return true
    end
    others.walk = nil
    return false
end

-- The index, always whole: what is left of its build is done at once.
local function Others()
    if not P.others or P.others.walk then
        if ns.Work.IsActive(INDEX_JOB) then
            ns.Work.Finish(INDEX_JOB)
        end
        repeat until not IndexChunk() -- no job, or one that ended by an error
    end
    return P.others
end

ns.RegisterEvent("PLAYER_LOGIN", function()
    if ns.db then
        ns.Work.Run(INDEX_JOB, IndexChunk)
    end
end)

-- The other players' cells that count (specs/027-import-export, research R5): every record while sharing is on,
-- only the imported ones while it is off. The views read others' cells only through this.
local function CountedOthers()
    local others = Others()
    return ns.Share.IsEnabled() and others or others.imported
end

-- The keys of the records CountedOthers holds, sorted, read from the store: a walk over the records needs no index.
local function CountedKeys()
    local enabled, keys = ns.Share.IsEnabled(), {}
    for key, record in pairs(ns.db.shared.records) do
        if CountedUnit(key, record) == "other" and (enabled or ns.Share.IsImported(key)) then
            table.insert(keys, key)
        end
    end
    table.sort(keys)
    return keys
end

-- True for a record key of the own ID: the live record, or one a roll froze under "<myID>@<epoch>".
local function IsOwnKey(key)
    local myID = ns.db.shared.myID
    return key == myID or (CatchDB.IsOtherKey(key) and CatchDB.ParseUnit(key) == myID)
end

local function OwnIndex()
    if not P.ownIndex then
        P.ownIndex = {}
        for key in pairs(ns.db.shared.mine) do
            AddToOwnIndex(key)
        end
        for key, record in pairs(ns.db.shared.records) do
            if IsOwnKey(key) and type(record) == "table" and type(record.builds) == "table" then
                for _, cells in pairs(record.builds) do
                    for place in pairs(type(cells) == "table" and cells or {}) do
                        AddToOwnIndex(place)
                    end
                end
            end
        end
    end
    return P.ownIndex
end

-- Adds the item IDs of every cell to `set` (item ID -> true).
local function AddItemsOf(set, cells)
    for _, cell in pairs(type(cells) == "table" and cells or {}) do
        if type(cell) == "table" and type(cell.i) == "table" then
            for itemID in pairs(cell.i) do
                set[itemID] = true
            end
        end
        -- The talent's extras (spec 028, research P10): a trophy that came as a Luremaster extra is caught too.
        if type(cell) == "table" and type(cell.l) == "table" then
            for _, part in pairs(cell.l) do
                for itemID in pairs(type(part) == "table" and type(part.i) == "table" and part.i or {}) do
                    set[itemID] = true
                end
            end
        end
    end
end

-- Item ID -> true for every item of the seed, built once per seed.
local seedItems, seedItemsOf

local function SeedItems()
    local cells = Seed().cells
    if seedItemsOf ~= cells then
        seedItems, seedItemsOf = {}, cells
        AddItemsOf(seedItems, cells)
    end
    return seedItems
end

-- Item ID -> true for every item of the own catch (shared.mine and the records of the own ID), built once and grown
-- by catches (P.ownItems: Settle in CatchDB.lua grows it).
local function OwnItems()
    if not P.ownItems then
        P.ownItems = {}
        AddItemsOf(P.ownItems, ns.db.shared.mine)
        for key, record in pairs(ns.db.shared.records) do
            if type(record) == "table" and record.id == ns.db.shared.myID and type(record.builds) == "table"
                and (key == record.id or CatchDB.IsOtherKey(key)) then
                for _, cells in pairs(record.builds) do
                    AddItemsOf(P.ownItems, cells)
                end
            end
        end
    end
    return P.ownItems
end

-- Whether the account's own catch (every character, every game version) holds the item: the trophy collection of
-- spec 023 reads it.
function CatchDB.IsOwnItem(itemID)
    return ns.db ~= nil and OwnItems()[itemID] == true
end

-- Shared with CatchDB/Views.lua and CatchDB/Events.lua through CatchDB.private.
P.SeedIndex, P.Others, P.Frozen, P.OwnIndex = SeedIndex, Others, Frozen, OwnIndex
P.CountedOthers, P.CountedKeys = CountedOthers, CountedKeys
P.SeedItems, P.OwnItems = SeedItems, OwnItems
P.IsOwnKey, P.IndexRecord, P.UnindexRecord = IsOwnKey, IndexRecord, UnindexRecord
