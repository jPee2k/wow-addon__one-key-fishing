-- CatchDB/Pools.lua: the other players' pool knowledge (docs/architecture/catch-db.md, specs/040-fishing-pools research
-- R13). Part of the module ns.CatchDB, layer 2. It walks the counted records (CountedOthers: every record with sharing
-- on, the imported ones with it off) for their k and counts distinct players per name (locale, folded name, IDs) and
-- per spot (points merged within Pools.MERGE_YARDS). A name or a spot of REPORTERS players or more, not on the seed's
-- blocklist and not against the bundled names (a bundled name of the same locale for other IDs wins), goes down to
-- Pools.SetShared with the seed's own pools table, after the index is built and on every SHARED_DATA_CHANGED (in frame
-- steps of STEP_RECORDS records). The seed's names are always carried.
local _, ns = ...
local CatchDB = ns.CatchDB
local P = CatchDB.private

local REPORTERS = 3 -- distinct players behind a name or a spot (the catalog's rule of three, NEW_ITEM_REPORTERS)
local STEP_RECORDS = 200 -- records walked per frame step

local generation = 0 -- a newer build drops an older one still stepping
local REBUILD_DELAY = 2 -- seconds without a change before a rebuild: a sync merges a record per frame step
local changedAt -- GetTime() of the last change while a rebuild is owed, nil when none is

local function Sorted(ids)
    local list = {}
    for i, id in ipairs(ids) do
        list[i] = id
    end
    table.sort(list)
    return list
end

-- The seed's blocklist: names folded per locale, spots as they are ({ x, y, ... } in tenths of a percent).
local function SeedBlocked(seed)
    local blocked = { names = {}, spots = {} }
    local from = type(seed.blocked) == "table" and seed.blocked or {}
    for locale, names in pairs(type(from.names) == "table" and from.names or {}) do
        blocked.names[locale] = {}
        for _, name in ipairs(type(names) == "table" and names or {}) do
            if type(name) == "string" then
                blocked.names[locale][ns.FoldCase(name)] = true
            end
        end
    end
    for mapID, flat in pairs(type(from.spots) == "table" and from.spots or {}) do
        if type(flat) == "table" then
            blocked.spots[mapID] = flat
        end
    end
    return blocked
end

-- A reported name of a locale is used unless blocked or a bundled name of the locale stands for other IDs.
local function NameAllowed(blocked, locale, folded, ids)
    if blocked.names[locale] and blocked.names[locale][folded] then
        return false
    end
    local bundled = ns.Pools.BundledIDs(locale, folded)
    return bundled == nil or table.concat(Sorted(bundled), ",") == table.concat(ids, ",")
end

-- The walk's state: names[key] = { locale, folded, ids, players }; points[mapID] = { { x, y, ids, players }, ... }
-- (players: the set of reporting record IDs; ids: the union of the kinds reported at the point).
local function NewWalk()
    return { names = {}, points = {} }
end

local function AddRecord(walk, record)
    local k = type(record) == "table" and record.k
    if type(k) ~= "table" then
        return
    end
    local id = record.id
    for _, entry in ipairs(type(k.n) == "table" and k.n or {}) do
        local ids = Sorted(entry.i)
        local folded = ns.FoldCase(entry.t)
        local key = entry.l .. "\n" .. folded .. "\n" .. table.concat(ids, ",")
        local name = walk.names[key] or { locale = entry.l, folded = folded, ids = ids, players = {} }
        name.players[id] = true
        walk.names[key] = name
    end
    for _, entry in ipairs(type(k.s) == "table" and k.s or {}) do
        local width, height = ns.Pools.MapYards(entry.m)
        if width then
            local x, y = entry.x / 10000, entry.y / 10000
            local list = walk.points[entry.m] or {}
            walk.points[entry.m] = list
            local near
            for _, point in ipairs(list) do
                if math.sqrt(((point.x - x) * width) ^ 2 + ((point.y - y) * height) ^ 2) <= ns.Pools.MERGE_YARDS then
                    near = point
                    break
                end
            end
            if not near then
                near = { x = x, y = y, ids = {}, players = {} }
                table.insert(list, near)
            end
            near.players[id] = true
            for _, objectID in ipairs(entry.i) do
                near.ids[objectID] = true
            end
        end
    end
end

-- The tables for Pools.SetShared: the seed's names and spots, then what REPORTERS players reported.
local function Finish(walk, seed)
    local blocked = SeedBlocked(seed)
    local names, spots = {}, {}
    local from = type(seed.names) == "table" and seed.names or {}
    for locale, list in pairs(from) do
        for _, entry in ipairs(type(list) == "table" and list or {}) do
            if type(entry) == "table" and type(entry[1]) == "string" then
                local ids = {}
                for i = 2, #entry do
                    table.insert(ids, entry[i])
                end
                names[locale] = names[locale] or {}
                names[locale][ns.FoldCase(entry[1])] = ids
            end
        end
    end
    for mapID, flat in pairs(type(seed.spots) == "table" and seed.spots or {}) do
        if type(flat) == "table" then
            spots[mapID] = {}
            for _, value in ipairs(flat) do
                table.insert(spots[mapID], value)
            end
        end
    end
    -- Names: the most reported group of a name wins; a tie goes to the lower IDs.
    local best = {}
    for _, name in pairs(walk.names) do
        local count = ns.CountKeys(name.players)
        local key = name.locale .. "\n" .. name.folded
        local held = best[key]
        local idText = table.concat(name.ids, ",")
        if count >= REPORTERS and NameAllowed(blocked, name.locale, name.folded, name.ids)
            and (not held or count > held.count or (count == held.count and idText < held.idText)) then
            best[key] = { name = name, count = count, idText = idText }
        end
    end
    for _, held in pairs(best) do
        local name = held.name
        names[name.locale] = names[name.locale] or {}
        if not names[name.locale][name.folded] then -- the seed's own name stays
            names[name.locale][name.folded] = name.ids
        end
    end
    for mapID, list in pairs(walk.points) do
        for _, point in ipairs(list) do
            if ns.CountKeys(point.players) >= REPORTERS then
                local ids = {}
                for objectID in pairs(point.ids) do
                    table.insert(ids, objectID)
                end
                local mask = ns.Pools.MaskOf(ids)
                if mask > 0 then
                    spots[mapID] = spots[mapID] or {}
                    table.insert(spots[mapID], math.floor(point.x * 1000 + 0.5))
                    table.insert(spots[mapID], math.floor(point.y * 1000 + 0.5))
                    table.insert(spots[mapID], mask)
                end
            end
        end
    end
    ns.Pools.SetShared(names, spots, blocked)
end

-- Builds the shared knowledge anew: at once for up to STEP_RECORDS counted records, else in frame steps.
function CatchDB.RebuildPoolKnowledge()
    if not (ns.db and ns.Pools) then
        return
    end
    generation = generation + 1
    local mine = generation
    local seed = P.SeedField("pools")
    local keys = {}
    for key in pairs(P.CountedOthers().byRecord) do
        table.insert(keys, key)
    end
    table.sort(keys)
    local walk, index = NewWalk(), 0
    local function Step()
        if mine ~= generation then
            return
        end
        local last = math.min(#keys, index + STEP_RECORDS)
        for i = index + 1, last do
            AddRecord(walk, ns.db.shared.records[keys[i]])
        end
        index = last
        if index < #keys then
            C_Timer.After(0, function() ns.Safe("CatchDB.RebuildPoolKnowledge", Step) end)
        else
            Finish(walk, seed)
        end
    end
    Step()
end

ns.RegisterEvent("PLAYER_LOGIN", function()
    CatchDB.RebuildPoolKnowledge()
end)

-- The rebuild owed by changes, once they stopped for REBUILD_DELAY: not in the frame of each change, where it would
-- rebuild the counted records' index that CatchDB/Events.lua just dropped, at every merge of a sync.
local function RebuildWhenQuiet()
    local wait = changedAt and changedAt + REBUILD_DELAY - GetTime()
    if not wait then
        return
    end
    if wait > 0 then
        C_Timer.After(wait, function() ns.Safe("CatchDB.RebuildPoolKnowledge", RebuildWhenQuiet) end)
        return
    end
    changedAt = nil
    CatchDB.RebuildPoolKnowledge()
end

ns.On("SHARED_DATA_CHANGED", function(_, store)
    if store ~= nil and ns.db and store ~= ns.db.shared then
        return
    end
    local owed = changedAt ~= nil
    changedAt = GetTime()
    if not owed then
        C_Timer.After(REBUILD_DELAY, function() ns.Safe("CatchDB.RebuildPoolKnowledge", RebuildWhenQuiet) end)
    end
end)
