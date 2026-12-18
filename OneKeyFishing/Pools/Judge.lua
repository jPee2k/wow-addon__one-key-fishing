-- Pools/Judge.lua: each cast's judgment, pool or open water (docs/architecture/pools.md, specs/040-fishing-pools
-- research R5, R6, R8, R9, R11). Layer 1 (Game). At a cast's start the player's map position and facing are kept; at
-- its loot or its miss the cast is judged, in this order: a base loot slot with a pool-only item of a kind of the zone
-- ("certain"); loot that fits the hover's kinds ("hover"), else the kinds of a spot ahead ("geometry"), else the
-- sticky pool ("sticky"), else open water; a miss counts for a valid hover or sticky pool. The catch database
-- asks Pools.CastJudgment / IsPoolCast for the cast it settles; the judgment is never sent in a message (CLAUDE.md).
-- This file loads before CatchDB/, so its handlers of FISH_CAUGHT and FISH_MISSED run first.
local _, ns = ...
local Pools = ns.Pools
local P = Pools.private

P.GEO_NEAR, P.GEO_FAR = 6, 27 -- yards: a spot counts between these (the cast lands 10 to 20 yards ahead, R5)
P.GEO_ANGLE = 17.5 -- degrees each side of the facing (the cast's spread)
P.GEO_SLACK = 7 -- yards: the pool's radius 4 and the data's precision 3, widening the angle near the player
P.STICKY_SECONDS = 40
P.STICKY_YARDS = 3
P.KEEP_CASTS = 10

local starts = {} -- castID -> { mapID, x, y, facing, time } at the cast's start (the last KEEP_CASTS)
local judged = {} -- castID -> { how, ids }
local judgedOrder = {} -- castIDs judged, oldest first
local sticky -- { ids, mapID, x, y, facing, lastEnd, catches }

local function Kinds()
    return ns.GameData.Pools
end

---------------------------------------------------------------------------
-- The geometry (research R5)
---------------------------------------------------------------------------
-- The spot ahead of a cast's start: of the spots within reach and angle, the one nearest to ESTIMATE_YARDS among those
-- whose kinds the base loot fits (every spot ahead without `base`: a catch never marks a spot of another kind), and
-- with `confirmedOnly` among the confirmed ones only. Nil when none is, or without a map position, a map size or a
-- facing.
function P.Geometry(start, base, confirmedOnly)
    if not (start and start.mapID and start.x and start.facing) then
        return nil
    end
    local width, height = P.MapYards(start.mapID)
    if not width then
        return nil
    end
    local best, bestOff
    for _, spot in ipairs(Pools.Spots(start.mapID)) do
        local dx, dy = (spot.x - start.x) * width, (spot.y - start.y) * height
        local distance = math.sqrt(dx * dx + dy * dy)
        if distance >= P.GEO_NEAR and distance <= P.GEO_FAR then
            -- Map space: north is -y, west is -x, the facing turns counterclockwise from north (spike 2, check 3).
            local bearing = math.atan2(-dx, -dy)
            local limit = P.GEO_ANGLE + math.deg(math.asin(math.min(1, P.GEO_SLACK / distance)))
            if P.Turn(bearing, start.facing) <= limit then
                local off = math.abs(distance - P.ESTIMATE_YARDS)
                if (not bestOff or off < bestOff) and not (confirmedOnly and not spot.confirmed)
                    and not (base and not P.Fits(base, Pools.KindIDs(spot.mask))) then
                    best, bestOff = spot, off
                end
            end
        end
    end
    return best
end

---------------------------------------------------------------------------
-- The loot (research R6): only the base slots of Luremaster.Sort
---------------------------------------------------------------------------
-- The base items of a catch: the camp's and the talent's extras and the fished quest items left out.
function P.BaseItems(items, castID)
    local sorted = ns.Luremaster.Sort(items, castID)
    local base = {}
    for i, item in ipairs(items or {}) do
        if sorted.base[i] then
            table.insert(base, item)
        end
    end
    return base
end

local function IsGrey(item)
    return item.quality == 0
end

-- True when every base item is in the union of the kinds' tables and none is grey; a partial kind among them fits
-- any base loot without a grey item.
function P.Fits(base, ids)
    if not ids or #ids == 0 then
        return false
    end
    local partial = false
    for _, id in ipairs(ids) do
        local kind = Kinds().KINDS[id]
        partial = partial or (kind and kind.partial) or false
    end
    for _, item in ipairs(base) do
        if IsGrey(item) then
            return false
        end
        if not partial then
            local found = false
            for _, id in ipairs(ids) do
                local kind = Kinds().KINDS[id]
                if kind and kind.items[item.itemID] then
                    found = true
                    break
                end
            end
            if not found then
                return false
            end
        end
    end
    return true
end

local function ListsZone(kind, mapID)
    for _, zone in ipairs(kind.zones or {}) do
        if zone == mapID then
            return true
        end
    end
    return false
end

-- The kinds a pool-only base item proves, or nil: the kinds whose table holds it and that spawn on the cast's map; in
-- an instance (no map position) the hover's kinds that hold it.
function P.Certain(base, mapID, currentHover)
    local ids = {}
    for _, item in ipairs(base) do
        if Kinds().ONLY[item.itemID] then
            for _, id in ipairs(Kinds().ORDER) do
                local kind = Kinds().KINDS[id]
                if kind.items[item.itemID] and mapID and ListsZone(kind, mapID) then
                    table.insert(ids, id)
                end
            end
            if #ids == 0 and not mapID and currentHover then
                for _, id in ipairs(currentHover.ids) do
                    if Kinds().KINDS[id] and Kinds().KINDS[id].items[item.itemID] then
                        table.insert(ids, id)
                    end
                end
            end
            if #ids > 0 then
                return ids
            end
        end
    end
    return nil
end

---------------------------------------------------------------------------
-- The sticky pool (research R9)
---------------------------------------------------------------------------
local function MaxCatches(ids)
    local max = 0
    for _, id in ipairs(ids) do
        local kind = Kinds().KINDS[id]
        max = math.max(max, kind and kind.max or 0)
    end
    return max
end

-- The sticky pool when the cast that started at `start` is in it, else nil.
local function StickyFor(start)
    if not (sticky and start) then
        return nil
    end
    if start.time - sticky.lastEnd > P.STICKY_SECONDS or start.mapID ~= sticky.mapID
        or sticky.catches >= MaxCatches(sticky.ids) then
        return nil
    end
    -- On a map without a size the move is not measured.
    if sticky.x and start.x then
        local yards = P.Yards(start.mapID, sticky, start)
        if yards and yards > P.STICKY_YARDS then
            return nil
        end
    elseif sticky.x or start.x then
        return nil
    end
    if sticky.facing and start.facing and P.Turn(sticky.facing, start.facing) > P.STICKY_TURN then
        return nil
    end
    return sticky
end

-- A pool catch keeps or starts the sticky pool at the cast's place: its count goes on only for a catch of the same
-- kinds (one judged into another pool starts it again).
local function KeepSticky(start, ids, inSticky)
    local same = inSticky ~= nil and table.concat(inSticky.ids, ",") == table.concat(ids, ",")
    local catches = same and inSticky.catches + 1 or 1
    sticky = { ids = ids, mapID = start.mapID, x = start.x, y = start.y, facing = start.facing, lastEnd = GetTime(),
        catches = catches }
end

---------------------------------------------------------------------------
-- The judgment (research R8)
---------------------------------------------------------------------------
local function Store(castID, how, ids)
    if not judged[castID] then
        table.insert(judgedOrder, castID)
    end
    judged[castID] = { how = how, ids = ids or {} }
    while #judgedOrder > P.KEEP_CASTS do
        judged[table.remove(judgedOrder, 1)] = nil
    end
    starts[castID] = nil
end

-- A cast without base loot (a miss, a cut cast, quest items only): a valid hover or sticky pool makes it a pool cast.
local function JudgeMiss(castID)
    local start = starts[castID] or P.PlayerPlace()
    local currentHover = P.Hover()
    if currentHover then
        Store(castID, "hover", currentHover.ids)
        return
    end
    local inSticky = StickyFor(start)
    if inSticky then
        inSticky.lastEnd = GetTime()
        Store(castID, "sticky", inSticky.ids)
        return
    end
    Store(castID, "open")
end

-- The IDs of `ids` that `within` also holds; `ids` itself when they share none (or without `within`).
local function Narrow(ids, within)
    if not within then
        return ids
    end
    local kept = {}
    for _, id in ipairs(ids) do
        for _, other in ipairs(within) do
            if id == other then
                table.insert(kept, id)
                break
            end
        end
    end
    return #kept > 0 and kept or ids
end

local function JudgeCatch(castID, items)
    local start = starts[castID] or P.PlayerPlace()
    local base = P.BaseItems(items, castID)
    if #base == 0 then
        JudgeMiss(castID)
        return
    end
    local currentHover = P.Hover()
    local inSticky = StickyFor(start)
    local how, ids
    local certain = P.Certain(base, start.x and start.mapID or nil, currentHover)
    -- Every spot ahead narrows a certain cast and takes the mark of a pool cast (how a faint spot gets confirmed,
    -- research R11); the geometry alone judges a cast only by a confirmed spot: a faint one is a bundled spawn point
    -- whose pool may not be up, and fitting loot from open water would count as pool catches and confirm it (the
    -- review of 2026-12-18).
    local spot = P.Geometry(start, base)
    local confirmedSpot = spot and (spot.confirmed and spot or P.Geometry(start, base, true))
    if certain then
        -- Every kind of the zone that holds the item: the hover's and then the spot's kinds narrow it (the own point
        -- and the sticky pool take the pool's kinds, not every kind of the zone).
        ids = Narrow(certain, currentHover and currentHover.ids)
        how, ids = "certain", Narrow(ids, spot and Pools.KindIDs(spot.mask))
    elseif currentHover and P.Fits(base, currentHover.ids) then
        how, ids = "hover", currentHover.ids
    elseif confirmedSpot then
        -- The confirmed spot ahead whose kinds the loot fits; spots ahead that it does not fit leave the cast to the
        -- sticky pool (research R8), as a hover the loot does not fit leaves it to both. The mark goes on that spot.
        how, ids, spot = "geometry", Pools.KindIDs(confirmedSpot.mask), confirmedSpot
    elseif inSticky and P.Fits(base, inSticky.ids) then
        how, ids = "sticky", inSticky.ids
    end
    if not how then
        sticky = nil -- a catch that does not fit ends the sticky pool
        Store(castID, "open")
        return
    end
    KeepSticky(start, ids, inSticky)
    Store(castID, how, ids)
    -- The learning (research R7): a certain cast while the mouse last rested on a name no table holds, and no valid
    -- hover of a known pool whose kinds hold the item explains the catch (an object beside the pool hovered after it,
    -- such as a Fishing Rack, is no pool).
    local unknown = how == "certain" and P.UnknownHover()
    local explained = unknown and currentHover ~= nil
        and (currentHover.time > unknown.time or Narrow(certain, currentHover.ids) ~= certain)
    if unknown and not explained then
        P.Learn(unknown, certain, start)
    end
    P.MarkPoint(start, ids, spot)
end

-- { how, ids } of a cast: how "certain", "hover", "geometry", "sticky" or "open"; ids the candidate object IDs. Nil
-- for a cast not judged or older than the last KEEP_CASTS.
function Pools.CastJudgment(castID)
    return castID and judged[castID] or nil
end

-- True when the cast went into a pool (every judgment but "open").
function Pools.IsPoolCast(castID)
    local judgment = castID and judged[castID]
    return judgment ~= nil and judgment.how ~= "open"
end

-- The sticky pool and the last judgments, for the debug report.
function P.Sticky()
    return sticky
end

function P.Judgments()
    local list = {}
    for _, castID in ipairs(judgedOrder) do
        table.insert(list, { castID = castID, how = judged[castID].how, ids = judged[castID].ids })
    end
    return list
end

ns.On("FISHING_CAST_START", function()
    local castID = ns.GetFishingCastID()
    if castID then
        starts[castID] = P.PlayerPlace()
        for id in pairs(starts) do
            if id <= castID - P.KEEP_CASTS then
                starts[id] = nil
            end
        end
    end
end)

-- A catch settles its cast; the catch database drops every earlier unsettled one (CatchDB/Events.lua), and so do we.
ns.On("FISH_CAUGHT", function(items, castID)
    if castID then
        for id in pairs(starts) do
            if id < castID then
                starts[id] = nil
            end
        end
        JudgeCatch(castID, items)
    end
end)

-- A miss settles that cast and every earlier one not judged yet (Catch.lua), each as a miss.
ns.On("FISH_MISSED", function(castID)
    if not castID then
        return
    end
    local earlier = {}
    for id in pairs(starts) do
        if id < castID and not judged[id] then
            table.insert(earlier, id)
        end
    end
    table.sort(earlier)
    for _, id in ipairs(earlier) do
        JudgeMiss(id)
    end
    JudgeMiss(castID)
end)
