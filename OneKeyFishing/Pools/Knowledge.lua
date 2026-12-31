-- Pools/Knowledge.lua: the fishing pools' knowledge (docs/architecture/pools.md, specs/040-fishing-pools research R7,
-- R10, R11, R13, R15). Layer 1 (Game). A pool has no ID for an addon: its name under the mouse is looked up in the
-- name tables (bundled GameData.PoolNames, the names this client learned, the shared ones of other players) and
-- becomes object IDs at once (constitution 1.10.0, Principle II); only the name tables hold a name. The spots of a map
-- are the bundled points (GameData.PoolSpots), the seed's and the shared ones (pushed down by CatchDB/Pools.lua through
-- Pools.SetShared) and the own points this account's pool catches marked, merged within MERGE_YARDS.
-- Files: Knowledge.lua (this), Hover.lua (the object under the mouse, the notices), Judge.lua (each cast's judgment).
local _, ns = ...

local Pools = {}
ns.Pools = Pools
local P = {} -- shared by the three files of Pools/ (no other folder reads it)
Pools.private = P

P.MERGE_YARDS = 8 -- one pool: the sources round to a tenth of a percent (up to 7 yards), pools stand 30 yards apart
Pools.MERGE_YARDS = P.MERGE_YARDS -- CatchDB/Pools.lua merges the reported points by it
P.MAX_OWN_POINTS = 400 -- the own points over all maps; the least used go first
P.ESTIMATE_YARDS = 15 -- an own point without a known spot: this far ahead along the facing (the cast's middle reach)
P.MAX_LEARNED_NAMES = 64 -- per client locale; the oldest candidates go first, learned names last
P.LEARN_VISITS = 2 -- visits on different spots (or 30 minutes apart) that teach a name (research R7)
P.MAX_NAME_SPOTS = 8 -- the visits' spots a candidate keeps
-- The record's k (spec 040 data-model): public, the catch database's check reads them.
Pools.MAX_RECORD_NAMES = 32 -- k.n
Pools.MAX_RECORD_POINTS = 200 -- k.s
Pools.MAX_RECORD_IDS = 8 -- the object IDs of one entry
Pools.MAX_NAME_BYTES = 64

local stamp = 0 -- raised by every change of the knowledge
local shared = { names = {}, spots = {}, blocked = { names = {}, spots = {} } }
local spotCache = {} -- mapID -> its spots, until P.Changed drops them
local bundledNames = {} -- locale -> folded name -> { objectID, ... }

---------------------------------------------------------------------------
-- Kinds and masks
---------------------------------------------------------------------------
local function Kinds()
    return ns.GameData.Pools
end

-- The index of each kind in ORDER (its bit in a mask is 2^(index - 1)).
local kindIndex
local function IndexOf(id)
    if not kindIndex then
        kindIndex = {}
        for i, objectID in ipairs(Kinds().ORDER) do
            kindIndex[objectID] = i
        end
    end
    return kindIndex[id]
end

local function HasBit(mask, index)
    return math.floor((mask or 0) / 2 ^ (index - 1)) % 2 == 1
end

-- The mask of a list of object IDs (unknown IDs left out).
function P.MaskOf(ids)
    local mask = 0
    for _, id in ipairs(ids or {}) do
        local index = IndexOf(id)
        if index and not HasBit(mask, index) then
            mask = mask + 2 ^ (index - 1)
        end
    end
    return mask
end

Pools.MaskOf = P.MaskOf -- CatchDB/Pools.lua: the mask of the reported kinds

-- The union of two masks.
function P.MaskOr(a, b)
    local mask = a or 0
    for index = 1, #Kinds().ORDER do
        if HasBit(b, index) and not HasBit(mask, index) then
            mask = mask + 2 ^ (index - 1)
        end
    end
    return mask
end

-- The object IDs of a spot's mask, in ORDER.
function Pools.KindIDs(mask)
    local ids = {}
    for index, id in ipairs(Kinds().ORDER) do
        if HasBit(mask, index) then
            table.insert(ids, id)
        end
    end
    return ids
end

-- The IDs of `ids` that spawn on mapID; all of them when none does (or without a map).
function P.NarrowToZone(ids, mapID)
    local kept = {}
    for _, id in ipairs(ids or {}) do
        local kind = Kinds().KINDS[id]
        for _, zone in ipairs(kind and kind.zones or {}) do
            if zone == mapID then
                table.insert(kept, id)
                break
            end
        end
    end
    return #kept > 0 and kept or ids
end

---------------------------------------------------------------------------
-- Places: the player's map position and facing, yards on a map
---------------------------------------------------------------------------
-- The player's facing in radians, nil when the game gives none or a secret value.
function P.Facing()
    local facing = GetPlayerFacing()
    if type(facing) ~= "number" or ns.IsSecret(facing) then
        return nil
    end
    return facing
end

-- { mapID, x, y, facing, time } of the player now; x and y nil without a position (an instance), mapID nil without a
-- map.
function P.PlayerPlace()
    local mapID = C_Map.GetBestMapForUnit("player")
    local place = { mapID = mapID, facing = P.Facing(), time = GetTime() }
    local position = mapID and C_Map.GetPlayerMapPosition(mapID, "player")
    if position then
        place.x, place.y = position:GetXY()
    end
    return place
end

-- The map's size in yards (width, height), or nil when the game gives none.
function P.MapYards(mapID)
    local width, height = C_Map.GetMapWorldSize(mapID)
    if not (width and height and width > 0 and height > 0) then
        return nil
    end
    return width, height
end
Pools.MapYards = P.MapYards -- CatchDB/Pools.lua merges the reported points by yards

-- Yards between two points of a map of this size (map fractions).
local function Distance(x1, y1, x2, y2, width, height)
    return math.sqrt(((x1 - x2) * width) ^ 2 + ((y1 - y2) * height) ^ 2)
end

-- Yards between two points { x, y } of one map (map fractions), nil when the map has no size.
function P.Yards(mapID, a, b)
    local width, height = P.MapYards(mapID)
    if not width then
        return nil
    end
    return Distance(a.x, a.y, b.x, b.y, width, height)
end

-- The point ESTIMATE_YARDS ahead of a place { mapID, x, y, facing } (map fractions: the bearing of R5 turned around,
-- -d sin(f), -d cos(f) in map yards), or nil without a position, a facing or the map's size.
function P.Ahead(place)
    if not (place and place.mapID and place.x and place.y and place.facing) then
        return nil
    end
    local width, height = P.MapYards(place.mapID)
    if not width then
        return nil
    end
    return place.x - P.ESTIMATE_YARDS * math.sin(place.facing) / width,
        place.y - P.ESTIMATE_YARDS * math.cos(place.facing) / height
end

-- The angle between two facings in degrees (0 to 180).
function P.Turn(a, b)
    local diff = math.abs(a - b) % (2 * math.pi)
    if diff > math.pi then
        diff = 2 * math.pi - diff
    end
    return math.deg(diff)
end

---------------------------------------------------------------------------
-- The stamp and the message
---------------------------------------------------------------------------
function Pools.Stamp()
    return stamp
end

-- The knowledge changed: the spots of `maps` (a set of map IDs; every map's without it) are built again.
function P.Changed(maps)
    stamp = stamp + 1
    if maps then
        for mapID in pairs(maps) do
            spotCache[mapID] = nil
        end
    else
        spotCache = {}
    end
    ns.Fire("POOLS_CHANGED")
end

---------------------------------------------------------------------------
-- Names (research R3, R7, R15): the name under the mouse becomes IDs
---------------------------------------------------------------------------
local function SortByOrder(ids)
    table.sort(ids, function(a, b) return (IndexOf(a) or 0) < (IndexOf(b) or 0) end)
    return ids
end

-- The bundled names of one locale, folded, built once on first use: [folded] = { objectID, ... } (a name two kinds
-- share lists both).
local function BundledNames(locale)
    local names = bundledNames[locale]
    if not names then
        names = {}
        for id, byLocale in pairs(ns.GameData.PoolNames) do
            local name = byLocale[locale]
            if type(name) == "string" and name ~= "" then
                local folded = ns.FoldCase(name)
                names[folded] = names[folded] or {}
                table.insert(names[folded], id)
            end
        end
        for _, ids in pairs(names) do
            SortByOrder(ids)
        end
        bundledNames[locale] = names
    end
    return names
end
P.BundledNames = BundledNames

-- The object IDs a bundled name (folded) stands for in a locale, or nil (CatchDB/Pools.lua: a reported name against
-- the bundled ones).
function Pools.BundledIDs(locale, folded)
    return BundledNames(locale)[folded]
end

-- The account's learned names of a locale ([folded] = entry), created on first use.
function P.LearnedNames(locale)
    local names = ns.db.pools.names
    names[locale] = names[locale] or {}
    return names[locale]
end

-- True when a folded name is never a pool: GameData.Pools.NOT_POOLS or the seed's blocklist of the locale.
function P.IsBlockedName(locale, folded)
    for _, name in ipairs(Kinds().NOT_POOLS[locale] or {}) do
        if ns.FoldCase(name) == folded then
            return true
        end
    end
    local blocked = shared.blocked.names[locale]
    return blocked ~= nil and blocked[folded] == true
end

-- The object IDs a name stands for in the client's locale and where they came from ("bundled", "learned", "shared"),
-- or nil. The text is the game's own (the world cursor's tooltip), folded here.
function P.LookupName(text)
    if type(text) ~= "string" or text == "" then
        return nil
    end
    local locale = ns.ClientLocale()
    local folded = ns.FoldCase(text)
    if P.IsBlockedName(locale, folded) then
        return nil
    end
    local ids = BundledNames(locale)[folded]
    if ids then
        return ids, "bundled"
    end
    local learned = ns.db and P.LearnedNames(locale)[folded]
    if learned and learned.learned and learned.ids then
        return learned.ids, "learned"
    end
    local names = shared.names[locale]
    if names and names[folded] then
        return names[folded], "shared"
    end
    return nil
end

---------------------------------------------------------------------------
-- The shared knowledge (research R13): pushed down by CatchDB/Pools.lua
---------------------------------------------------------------------------
local function Same(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then
        return a == b
    end
    for key, value in pairs(a) do
        if not Same(value, b[key]) then
            return false
        end
    end
    for key in pairs(b) do
        if a[key] == nil then
            return false
        end
    end
    return true
end

-- names[locale][folded] = { objectID, ... }; spots[uiMapID] = { x, y, mask, ... } (tenths of a percent): the seed's
-- and the ones 3 players reported, already filtered by CatchDB/Pools.lua (the blocklist, the bundled names); blocked =
-- { names = { [locale] = { [folded] = true } }, spots = { [uiMapID] = { x, y, ... } } }, the seed's blocklist, which
-- also hides a bundled name or spot. Called by CatchDB/Pools.lua only. Fires POOLS_CHANGED when anything changed.
function Pools.SetShared(names, spots, blocked)
    blocked = blocked or {}
    local new = {
        names = names or {},
        spots = spots or {},
        blocked = { names = blocked.names or {}, spots = blocked.spots or {} },
    }
    if Same(new, shared) then
        return
    end
    shared = new
    P.Changed()
end

---------------------------------------------------------------------------
-- The spots of a map (research R10)
---------------------------------------------------------------------------
-- The first of a list of points { x, y } within MERGE_YARDS of x, y on a map of this size, or nil.
local function PointNear(points, x, y, width, height)
    for _, point in ipairs(points) do
        if Distance(point.x, point.y, x, y, width, height) <= P.MERGE_YARDS then
            return point
        end
    end
end

-- Adds the flat list { x, y, mask, ... } (tenths of a percent) of one source to `spots`: a point within MERGE_YARDS
-- of a spot joins it (its kinds, its source; a confirming source confirms it), else it is a new spot.
local function AddPoints(spots, flat, source, confirms, width, height)
    for i = 1, #(flat or {}) - 2, 3 do
        local x, y = flat[i] / 1000, flat[i + 1] / 1000
        local near = PointNear(spots, x, y, width, height)
        if near then
            near.mask = P.MaskOr(near.mask, flat[i + 2])
            near.sources[source] = true
            near.confirmed = near.confirmed or confirms
        else
            table.insert(spots, { x = x, y = y, mask = flat[i + 2], sources = { [source] = true },
                confirmed = confirms })
        end
    end
end

-- True when a spot lies within MERGE_YARDS of one the seed's blocklist refuses (flat: { x, y, ... }).
local function Blocked(spot, flat, width, height)
    for i = 1, #(flat or {}) - 1, 2 do
        if Distance(spot.x, spot.y, flat[i] / 1000, flat[i + 1] / 1000, width, height) <= P.MERGE_YARDS then
            return true
        end
    end
    return false
end

-- The spots of a map: { { x, y, mask, confirmed, sources }, ... } (x, y map fractions; sources a set of "bundled",
-- "shared", "own"). Confirmed: the seed or 3 other players hold it ("shared"), or an own pool catch found it; else it
-- is a bundled spot only (faint). Kept until the knowledge of the map changes; the map layer keeps each spot's icon in
-- it. An empty list for a map without spots, and for one whose size the game does not give (yet): that one is not kept.
function Pools.Spots(mapID)
    if mapID and spotCache[mapID] then
        return spotCache[mapID]
    end
    local spots, width, height = {}, nil, nil
    if mapID then
        width, height = P.MapYards(mapID)
    end
    if not width then
        return spots
    end
    local points = {}
    AddPoints(points, ns.GameData.PoolSpots[mapID], "bundled", false, width, height)
    AddPoints(points, shared.spots[mapID], "shared", true, width, height)
    for _, spot in ipairs(points) do
        if not Blocked(spot, shared.blocked.spots[mapID], width, height) then
            table.insert(spots, spot)
        end
    end
    -- The own points: one on a known spot (any n) confirms it; a new one counts from its second pool catch.
    for _, point in ipairs(ns.db and ns.db.pools.points[mapID] or {}) do
        local near = PointNear(spots, point.x, point.y, width, height)
        if near then
            near.mask = P.MaskOr(near.mask, point.mask)
            near.sources.own = true
            near.confirmed = true
        elseif (point.n or 0) >= 2 then
            table.insert(spots, { x = point.x, y = point.y, mask = point.mask, sources = { own = true },
                confirmed = true })
        end
    end
    spotCache[mapID] = spots
    return spots
end

function Pools.HasSpots(mapID)
    return #Pools.Spots(mapID) > 0
end

-- The spot of mapID nearest to { x, y } and its distance in yards, or nil.
function Pools.NearestSpot(mapID, x, y)
    local spots, best, bestYards = Pools.Spots(mapID), nil, nil
    if #spots == 0 then
        return nil
    end
    local width, height = P.MapYards(mapID)
    for _, spot in ipairs(width and spots or {}) do
        local yards = Distance(spot.x, spot.y, x, y, width, height)
        if not bestYards or yards < bestYards then
            best, bestYards = spot, yards
        end
    end
    return best, bestYards
end

---------------------------------------------------------------------------
-- The own points (research R11): a pool catch marks its spot
---------------------------------------------------------------------------
local function OwnPointCount()
    local count = 0
    for _, points in pairs(ns.db.pools.points) do
        count = count + #points
    end
    return count
end

-- Drops the least used own point (the lowest n; the first of them in map order) until the limit holds; never the
-- point just added (keep), which could otherwise never reach its second catch once the limit is full. Returns the set
-- of the maps that lost one.
local function TrimOwnPoints(keep)
    local trimmed = {}
    while OwnPointCount() > P.MAX_OWN_POINTS do
        local worstMap, worstIndex, worstN
        for mapID, points in pairs(ns.db.pools.points) do
            for i, point in ipairs(points) do
                if point ~= keep and (not worstN or (point.n or 0) < worstN
                    or ((point.n or 0) == worstN and mapID < worstMap)) then
                    worstMap, worstIndex, worstN = mapID, i, point.n or 0
                end
            end
        end
        table.remove(ns.db.pools.points[worstMap], worstIndex)
        if #ns.db.pools.points[worstMap] == 0 then
            ns.db.pools.points[worstMap] = nil
        end
        trimmed[worstMap] = true
    end
    return trimmed
end

-- A pool catch (Judge.lua): start = the cast's { mapID, x, y, facing }, ids its candidate kinds, spot the geometry's
-- spot (nil without one). Marks the spot, or a point ESTIMATE_YARDS ahead along the facing; a mark within
-- MERGE_YARDS of an own point adds to it (an estimate averaged by n, a known position kept). Nothing without a map
-- position.
function P.MarkPoint(start, ids, spot)
    if not (ns.db and start and start.mapID and start.x and start.y) then
        return
    end
    local width, height = P.MapYards(start.mapID)
    if not width then
        return
    end
    local point
    if spot then
        point = { x = spot.x, y = spot.y, known = true }
    elseif start.facing then
        local x, y = P.Ahead(start)
        point = { x = x, y = y }
        local near, yards = Pools.NearestSpot(start.mapID, point.x, point.y)
        if near and yards <= P.MERGE_YARDS then
            point = { x = near.x, y = near.y, known = true }
        end
    else
        return
    end
    local mask = P.MaskOf(ids)
    local points = ns.db.pools.points
    points[start.mapID] = points[start.mapID] or {}
    local kept, changed = PointNear(points[start.mapID], point.x, point.y, width, height), {}
    if kept then
        local n = kept.n or 1
        if kept.known and n >= 2 and P.MaskOr(kept.mask, mask) == kept.mask then
            -- Its spot stays as it is: only the record's knowledge gets the count.
            kept.n, stamp = n + 1, stamp + 1
            return
        end
        if point.known and not kept.known then
            kept.x, kept.y, kept.known = point.x, point.y, true
        elseif not kept.known then
            kept.x = (kept.x * n + point.x) / (n + 1)
            kept.y = (kept.y * n + point.y) / (n + 1)
        end
        kept.n = n + 1
        kept.mask = P.MaskOr(kept.mask, mask)
    else
        local added = { x = point.x, y = point.y, mask = mask, n = 1, known = point.known or nil }
        table.insert(points[start.mapID], added)
        changed = TrimOwnPoints(added)
    end
    changed[start.mapID] = true
    P.Changed(changed)
end

---------------------------------------------------------------------------
-- Learning a name (research R7): visits of a name no table holds, at a certain cast in its hover
---------------------------------------------------------------------------
local function SameList(a, b)
    if #a ~= #b then
        return false
    end
    for i = 1, #a do
        if a[i] ~= b[i] then
            return false
        end
    end
    return true
end

local function Copy(list)
    local copy = {}
    for i, value in ipairs(list) do
        copy[i] = value
    end
    return copy
end

-- The name group of a cast's kinds: the IDs one enUS bundled name stands for, when every kind is in that one group (a
-- kind without an enUS name is a group of its own); nil when the kinds are of two groups.
function P.NameGroup(ids)
    local group
    for _, id in ipairs(ids or {}) do
        local names = ns.GameData.PoolNames[id]
        local own = names and names.enUS and BundledNames("enUS")[ns.FoldCase(names.enUS)] or { id }
        if group and not SameList(group, own) then
            return nil
        end
        group = group or own
    end
    return group
end

-- Drops entries until a locale holds MAX_LEARNED_NAMES: the oldest candidate first, a learned name only when none is
-- left.
local function TrimNames(names)
    while ns.CountKeys(names) > P.MAX_LEARNED_NAMES do
        -- A learned name is found by LookupName and never visited again, so its `last` stays old: candidates and
        -- names of two groups go first, a learned name only when nothing else is left.
        local oldest, oldestRank
        for folded, entry in pairs(names) do
            local rank = { entry.learned and 1 or 0, entry.last or 0, folded }
            if not oldestRank or rank[1] < oldestRank[1] or (rank[1] == oldestRank[1] and (rank[2] < oldestRank[2]
                or (rank[2] == oldestRank[2] and folded < oldestRank[3]))) then
                oldest, oldestRank = folded, rank
            end
        end
        names[oldest] = nil
    end
end

-- Drops the oldest spots of a candidate until MAX_NAME_SPOTS remain.
local function TrimSpots(spots)
    while #spots > P.MAX_NAME_SPOTS do
        local oldest = 1
        for i, visit in ipairs(spots) do
            if (visit.t or 0) < (spots[oldest].t or 0) then
                oldest = i
            end
        end
        table.remove(spots, oldest)
    end
end

-- A certain cast in the hover of a name no table holds (Judge.lua): unknown = { name, folded } of that hover, ids the
-- cast's kinds (of the zone), start the cast's place. A visit counts at the point the cast pointed at (P.Ahead) only
-- farther than NOTICE_YARDS from every earlier visit of the name on its map, whenever it was (research R7: one visit a
-- spot, so an object beside the water, such as a Fishing Hut hovered before a catch, is never learned at one place);
-- at LEARN_VISITS visits of one name group the name is learned for the client's locale. A visit for another group
-- drops the candidate for good (an entry with `other`, no IDs: a name of two groups is never
-- learned). Fires POOLS_CHANGED when a name is learned.
function P.Learn(unknown, ids, start)
    local x, y = P.Ahead(start)
    if not (ns.db and unknown and x) then
        return
    end
    local group = P.NameGroup(ids)
    if not group then
        return
    end
    local names = P.LearnedNames(ns.ClientLocale())
    local now = GetServerTime() or time()
    local entry = names[unknown.folded]
    if entry and (entry.learned or entry.other) then
        entry.last = now
        return
    end
    if entry and not SameList(entry.ids or {}, group) then
        names[unknown.folded] = { name = unknown.name, other = true, v = 0, last = now }
        return
    end
    if not entry then
        entry = { name = unknown.name, ids = Copy(group), v = 0, spots = {} }
        names[unknown.folded] = entry
    end
    entry.name, entry.last = unknown.name, now
    TrimNames(names)
    for _, visit in ipairs(entry.spots) do
        local yards = visit.m == start.mapID and P.Yards(start.mapID, visit, { x = x, y = y })
        if yards and yards <= P.NOTICE_YARDS then
            return
        end
    end
    table.insert(entry.spots, { m = start.mapID, x = x, y = y, t = now })
    TrimSpots(entry.spots)
    entry.v = entry.v + 1
    if entry.v >= P.LEARN_VISITS then
        entry.learned, entry.spots = true, nil
        P.unknownNames[unknown.folded] = nil
        P.Changed()
    end
end

---------------------------------------------------------------------------
-- The own knowledge for the record's k (research R12, data-model "The record's knowledge k")
---------------------------------------------------------------------------
local function Clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

-- True for a name the record may carry: 1 to MAX_NAME_BYTES bytes without control characters (also the catch
-- database's check).
function Pools.IsRecordName(text)
    return type(text) == "string" and #text >= 1 and #text <= Pools.MAX_NAME_BYTES and not text:find("%c")
end

-- { n = { { l, t, i, v }, ... }, s = { { m, x, y, i, v }, ... } }: the learned names (the newest first, at most
-- MAX_RECORD_NAMES) and the own points with n >= 2 or on a known spot (the most used first, at most
-- MAX_RECORD_POINTS), x and y in ten-thousandths of the map; nil when both are empty.
function Pools.OwnKnowledge()
    if not ns.db then
        return nil
    end
    local names = {}
    for locale, byName in pairs(ns.db.pools.names) do
        for folded, entry in pairs(byName) do
            if Kinds().LOCALES[locale] and entry.learned and type(entry.ids) == "table" and #entry.ids > 0
                and #entry.ids <= Pools.MAX_RECORD_IDS and Pools.IsRecordName(entry.name) then
                table.insert(names, { l = locale, t = entry.name, i = Copy(entry.ids),
                    v = Clamp(math.floor(entry.v or 1), 1, 10000), last = entry.last or 0, key = folded })
            end
        end
    end
    table.sort(names, function(a, b)
        if a.last ~= b.last then
            return a.last > b.last
        end
        return a.l .. a.key < b.l .. b.key
    end)
    for i = #names, 1, -1 do
        if i > Pools.MAX_RECORD_NAMES then
            names[i] = nil
        else
            names[i].last, names[i].key = nil, nil
        end
    end
    local points = {}
    for mapID, list in pairs(ns.db.pools.points) do
        for _, point in ipairs(list) do
            local ids = Pools.KindIDs(point.mask)
            if ((point.n or 0) >= 2 or point.known) and #ids > 0 and #ids <= Pools.MAX_RECORD_IDS then
                table.insert(points, { m = mapID, x = Clamp(math.floor(point.x * 10000 + 0.5), 0, 10000),
                    y = Clamp(math.floor(point.y * 10000 + 0.5), 0, 10000), i = ids,
                    v = Clamp(math.floor(point.n or 1), 1, 10000) })
            end
        end
    end
    table.sort(points, function(a, b)
        if a.v ~= b.v then
            return a.v > b.v
        end
        if a.m ~= b.m then
            return a.m < b.m
        end
        return a.x * 10001 + a.y < b.x * 10001 + b.y
    end)
    for i = #points, Pools.MAX_RECORD_POINTS + 1, -1 do
        points[i] = nil
    end
    if #names == 0 and #points == 0 then
        return nil
    end
    return { n = names, s = points }
end

---------------------------------------------------------------------------
-- The debug report (Core/Debug.lua, "Fishing pools"): English, not localized
---------------------------------------------------------------------------
local function IDs(ids)
    return #(ids or {}) > 0 and table.concat(ids, ",") or "-"
end

local function Count(list)
    local n = 0
    for _ in pairs(list or {}) do
        n = n + 1
    end
    return n
end

-- The hover, the sticky pool, the last judgments, the names and the current map's spots by source and state.
function Pools.Describe()
    local lines, now = {}, GetTime()
    local hover = P.Hover and P.Hover()
    table.insert(lines, hover and ("hover: %s, %d s ago"):format(IDs(hover.ids), math.floor(now - hover.time))
        or "hover: none")
    local sticky = P.Sticky and P.Sticky()
    table.insert(lines, sticky and ("sticky: %s, %d catches, %d s since the last cast"):format(IDs(sticky.ids),
        sticky.catches, math.floor(now - sticky.lastEnd)) or "sticky: none")
    local judgments = P.Judgments and P.Judgments() or {}
    for i = #judgments, math.max(1, #judgments - 4), -1 do
        local judgment = judgments[i]
        table.insert(lines, ("cast %d: %s %s"):format(judgment.castID, judgment.how, IDs(judgment.ids)))
    end
    local locale = ns.ClientLocale()
    local learned, candidates = 0, 0
    for _, entry in pairs(ns.db and P.LearnedNames(locale) or {}) do
        if entry.learned then
            learned = learned + 1
        elseif not entry.other then
            candidates = candidates + 1
        end
    end
    table.insert(lines, ("names (%s): bundled %d, learned %d, candidates %d, shared %d, unknown this session %d")
        :format(locale, Count(BundledNames(locale)), learned, candidates, Count(shared.names[locale]),
            Count(P.unknownNames)))
    local mapID = C_Map.GetBestMapForUnit("player")
    if mapID then
        local faint, confirmed, sources = 0, 0, { bundled = 0, shared = 0, own = 0 }
        for _, spot in ipairs(Pools.Spots(mapID)) do
            if spot.confirmed then
                confirmed = confirmed + 1
            else
                faint = faint + 1
            end
            for source in pairs(spot.sources) do
                sources[source] = sources[source] + 1
            end
        end
        table.insert(lines, ("map %d: %d spots (confirmed %d, faint %d; bundled %d, shared %d, own %d), own points %d")
            :format(mapID, faint + confirmed, confirmed, faint, sources.bundled, sources.shared, sources.own,
                #(ns.db and ns.db.pools.points[mapID] or {})))
    else
        table.insert(lines, "map: none")
    end
    return lines
end
