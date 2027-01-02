-- CatchDB/Views.lua: what the tabs, the catalog and the tooltips read: the sums of a place or a map over the
-- own tables, the seed and other players' records, with their weights (over the indexes of CatchDB/Index.lua); the
-- seed info; the Describe lines of the debug report.
local _, ns = ...
local CatchDB = ns.CatchDB
local P = CatchDB.private
local MAX_RANGE, SeedEpoch = CatchDB.MAX_RANGE, CatchDB.SeedEpoch
local CountKeys = ns.CountKeys -- Data.lua
local mapCache, MapRange, KeyMapID = P.mapCache, P.MapRange, P.KeyMapID
local BuildKey, Seed, SeedField = P.BuildKey, P.Seed, P.SeedField
local OlderBuild, OwnRecord = P.OlderBuild, P.OwnRecord
local SeedIndex, Frozen, OwnIndex = P.SeedIndex, P.Frozen, P.OwnIndex -- CatchDB/Index.lua
-- Other players' cells that count: all while sharing is on, the imported ones while it is off (spec 027).
local CountedOthers = P.CountedOthers
local SeedItems, OwnItems = P.SeedItems, P.OwnItems

---------------------------------------------------------------------------
-- Views
---------------------------------------------------------------------------
local LITTLE_DATA = 50 -- catches a scope needs before chances are shown
CatchDB.LITTLE_DATA = LITTLE_DATA -- also the exchange's "little data" (Share.lua)
-- Weights (specs/004-public-channel-sync, research.md R7): from WEIGHT_FROM contributions on, no other player's
-- contribution carries more than WEIGHT_SHARE of the weight in the shown numbers.
local WEIGHT_FROM, WEIGHT_SHARE = 5, 1 / 5
local NEW_ITEM_REPORTERS = 3 -- other contributions that must report an item neither the seed nor the own catch has

-- A sum also tallies who it comes from: the IDs of the records with a summed cell and the seed's largest k. The
-- seed and the own catch go into the sum itself; each other player's contribution into its own part, so it can be
-- weighted before the parts are added.
-- x: the catches weighted by casts, for the miss rate (a seed cell's own x, else its catches).
-- px, py, n: the summed positions of the cells that have one and their casts, for a spot's point; ranges: item ID ->
-- { min, max }, the skill ranges the item was caught in. These three are never weighted.
-- t, tc: the cells' casting seconds and catches before the water and camp bonus filters (those parts keep no time),
-- for the catches per hour of the best places (spec 024 research R1). Another player's are kept in its part and
-- weighted by its catches before the filters (from WEIGHT_FROM contributions on), and its time (and a seed cell's)
-- counts at least MIN_CAST_SECONDS a cast,
-- so a record claiming a cast a second cannot set a place's pace (a real cast and bite take longer). A seed cell the
-- harvest weighted has its t scaled with its c (tools/harvest.mjs scaleCell, from the seed after epoch 9; epoch 9
-- scaled it by its casts' factor, a slightly slower pace), so its c, not its raw r, goes with it.
-- l: the Luremaster part of the cells (spec 028, research P13), rank key -> { c, i, bc, bi }, summed before the
-- filters: the talent and the camp roll apart, so one rate serves every camp and water choice. bc and bi are the base
-- catches of the cells that hold the rank and each item's catches among them; lb = { c, i } the base of every cell
-- of the scope, also before the filters: the talent's extras are measured against the base where they were seen and
-- scaled to the scope's (BuildView). Another player's are kept in its part and weighted by the same factor as its
-- catches (BuildView), as the harvest scales them. talent: the switch's rank (nil: off).
local MIN_CAST_SECONDS = 5
local MIN_TALENT_BASE = 5 -- an item's base catches where the talent was seen before its extras are scaled up
local function NewSum()
    return { c = 0, m = 0, u = 0, x = 0, i = {}, a = {}, ids = {}, seedK = 0, seedUnweighted = 0, parts = {}, px = 0,
        py = 0, n = 0, ranges = {}, water = "all", bonus = "all", t = 0, tc = 0, l = {}, lb = { c = 0, i = {} } }
end

-- Adds a base (a raw cell's c and items' catches, or a sum's lb) into a { c, i } table, times factor (1 when nil).
local function AddBase(into, c, items, factor, fromCell)
    factor = factor or 1
    into.c = into.c + (tonumber(c) or 0) * factor
    for itemID, entry in pairs(type(items) == "table" and items or {}) do
        local catches
        if fromCell then
            catches = type(entry) == "table" and tonumber(entry[1]) or 0
        else
            catches = tonumber(entry) or 0
        end
        into.i[itemID] = (into.i[itemID] or 0) + catches * factor
    end
end

-- Adds a Luremaster part into a rank key -> { c, i, bc, bi } table, times factor (1 when nil): a raw cell's l with
-- the cell's base (cell given: bc its catches, bi its items' catches), or a sum's l with its own bc and bi.
local function AddTalent(into, l, factor, cell)
    if type(l) ~= "table" then
        return
    end
    factor = factor or 1
    for key, part in pairs(l) do
        if type(part) == "table" then
            local total = into[key] or { c = 0, i = {}, bc = 0, bi = {} }
            into[key] = total
            total.c = total.c + (tonumber(part.c) or 0) * factor
            for itemID, entry in pairs(type(part.i) == "table" and part.i or {}) do
                if type(entry) == "table" then
                    local sum = total.i[itemID] or { 0, 0 }
                    sum[1] = sum[1] + (tonumber(entry[1]) or 0) * factor
                    sum[2] = sum[2] + (tonumber(entry[2]) or 0) * factor
                    total.i[itemID] = sum
                end
            end
            local base = { c = total.bc, i = total.bi }
            if cell then
                AddBase(base, cell.c, cell.i, factor, true)
            else
                AddBase(base, part.bc, part.bi, factor)
            end
            total.bc = base.c
        end
    end
end

-- Another player's part of a sum, made on first use.
local function OtherPart(sum, id)
    local part = sum.parts[id]
    if not part then
        part = { c = 0, m = 0, u = 0, x = 0, i = {}, a = {}, t = 0, tc = 0, l = {}, lb = { c = 0, i = {} } }
        sum.parts[id] = part
    end
    return part
end

local function AddRanges(sum, cell, range)
    if not range or type(cell.i) ~= "table" then
        return
    end
    for itemID, entry in pairs(cell.i) do
        if type(entry) == "table" and (tonumber(entry[1]) or 0) > 0 then
            local span = sum.ranges[itemID]
            if span then
                span.min, span.max = math.min(span.min, range), math.max(span.max, range)
            else
                sum.ranges[itemID] = { min = range, max = range }
            end
        end
    end
end

-- AddCounts(target, cell, factor): CatchDB.lua; factor is the weight of the cell's counts (research.md R7 of part 3).
local AddCounts, PartMask = P.AddCounts, P.PartMask

-- A cell read through the water filter (specs/005-catch-catalog, research R5): "pool" its pool part, "open" the
-- rest, misses and cut casts too (spec 040 research R17: a pool cast is judged by Pools/Judge.lua, a miss included).
-- A cell without a pool part is all open water; a part of an older build has no m (its misses read as 0 here, and the
-- view shows no miss rate: AddCell marks the sum). The harvest's x and r give way to the filtered catches.
local function ThroughWater(cell, water)
    if water == nil or water == "all" then
        return cell
    end
    local pool = type(cell.p) == "table" and cell.p or nil
    local poolCatches = pool and tonumber(pool.c) or 0
    local poolMisses = pool and tonumber(pool.m) or 0
    local poolCut = pool and tonumber(pool.u) or 0
    local poolItems = pool and type(pool.i) == "table" and pool.i or {}
    if water == "pool" then
        return { c = poolCatches, m = poolMisses, u = poolCut, i = poolItems, k = cell.k, a = cell.a }
    end
    local items = {}
    for itemID, entry in pairs(type(cell.i) == "table" and cell.i or {}) do
        local inPool = poolItems[itemID]
        if type(entry) == "table" then
            items[itemID] = { (tonumber(entry[1]) or 0) - (inPool and tonumber(inPool[1]) or 0),
                (tonumber(entry[2]) or 0) - (inPool and tonumber(inPool[2]) or 0) }
        end
    end
    return { c = (tonumber(cell.c) or 0) - poolCatches, m = (tonumber(cell.m) or 0) - poolMisses,
        u = (tonumber(cell.u) or 0) - poolCut, i = items, k = cell.k, a = cell.a }
end

-- The camp bonuses (specs/020-camp-buffs), in rank order: a later one is the higher bonus. What a bonus is (its bit,
-- its known items) is Camp's (Fishing/Camp.lua); a part's key is CatchDB.lua's (PartMask).
local BONUSES = ns.GameData.CampBonuses
local Camp = ns.Camp

-- The cell's bonus parts as a table, or nil.
local function Parts(cell)
    return type(cell.q) == "table" and cell.q or nil
end

-- a with the known bonus bits of b added: the union of two masks, without bits this version does not know.
local function OrMasks(a, b)
    for _, bonus in ipairs(BONUSES) do
        if Camp.HasBit(b, bonus.key) and not Camp.HasBit(a, bonus.key) then
            a = a + bonus.bit
        end
    end
    return a
end

-- The union of the masks of a cell's parts: the bonuses the cell holds data for.
local function PartsUnion(parts)
    local union = 0
    for key in pairs(parts) do
        local mask = PartMask(key)
        if mask then
            union = OrMasks(union, mask)
        end
    end
    return union
end

-- A cell read through the camp bonus filter (specs/020-camp-buffs, research R6, R15): a bonus key sums the parts
-- whose mask has its bit (a cast under both bonuses counts for both); "none" is the cell minus all its parts, each
-- cast once, a part of a mask this version does not know included. A key takes a seed cell's players (the largest k
-- of its parts), raw catches (r) and catches weighted by casts (x) from those parts; "none" keeps the cell's k and
-- drops r and x of a cell it reduces, as the water filter does. A cell without parts is all "none": it is read whole,
-- r and x included, so a place without bonus data shows the same numbers under "none" as under "all".
local function ThroughBonus(cell, bonus)
    local parts = Parts(cell)
    if bonus == "none" then
        if not parts then
            return cell -- read only
        end
        local out = { c = 0, m = 0, u = 0, i = {}, k = cell.k, a = cell.a }
        AddCounts(out, cell)
        for _, part in pairs(parts) do
            if type(part) == "table" then
                AddCounts(out, part, -1)
            end
        end
        return out
    end
    local out = { c = 0, m = 0, u = 0, i = {}, a = cell.a, r = 0, x = 0 }
    local k
    for key, part in pairs(parts or {}) do
        local mask = PartMask(key)
        if mask and type(part) == "table" and Camp.HasBit(mask, bonus) then
            AddCounts(out, part)
            local c = tonumber(part.c) or 0
            out.r, out.x = out.r + (tonumber(part.r) or c), out.x + (tonumber(part.x) or c)
            if tonumber(part.k) then
                k = math.max(k or 0, tonumber(part.k))
            end
        end
    end
    out.k = k or cell.k
    return out
end

-- Marks who holds an item: the seed (a flag), the own catch, or another record's ID.
local function MarkHolder(byItem, itemID, source)
    local holder = byItem[itemID] or {}
    byItem[itemID] = holder
    if source.seed then
        holder.seed = true
    elseif source.other then
        holder.ids = holder.ids or {}
        holder.ids[source.id] = true
    else
        holder.own = true
    end
end

-- Who holds each item under each bonus the sum asks about (research R7 of spec 020): holders[key][itemID], from the
-- raw cell's parts.
local function AddHolders(sum, parts, source)
    for partKey, part in pairs(parts) do
        local mask = PartMask(partKey)
        if mask and type(part) == "table" and type(part.i) == "table" then
            for key, byItem in pairs(sum.holders) do
                if Camp.HasBit(mask, key) then
                    for itemID, entry in pairs(part.i) do
                        if type(entry) == "table" and (tonumber(entry[1]) or 0) > 0 then
                            MarkHolder(byItem, itemID, source)
                        end
                    end
                end
            end
        end
    end
end

-- A scope's sum also gathers what its items' camp bonus tags need (BuildView, Tag), only what its filter reads: the
-- holders of the bonuses it may tag from the data (none under "none" or the source "mine"); under "all" one sub-sum
-- per bonus, under a key the unfiltered catches of each item.
local function StartTagSums(sum, mine)
    sum.tagged = true
    if sum.bonus ~= "none" and not mine then
        sum.holders = {}
        for _, bonus in ipairs(BONUSES) do
            if sum.bonus == "all" or sum.bonus == bonus.key then
                sum.holders[bonus.key] = {}
            end
        end
    end
    if sum.bonus == "all" then
        sum.subs = {}
    elseif sum.holders then
        sum.rawAll = {}
    end
end

-- range: the skill range of the cell's place key.
local function AddCell(sum, cell, source, range)
    if type(cell) ~= "table" then
        return
    end
    -- The camp bonus tag's sums, from the raw cell in the same pass (research R7 of spec 020).
    local parts = sum.tagged and Parts(cell)
    if parts then
        if sum.holders then
            AddHolders(sum, parts, source)
        end
        if sum.subs then
            local union = PartsUnion(parts)
            for _, bonus in ipairs(BONUSES) do
                if Camp.HasBit(union, bonus.key) then
                    local sub = sum.subs[bonus.key]
                    if not sub then
                        sub = NewSum()
                        sub.bonus, sub.talent = bonus.key, sum.talent
                        sum.subs[bonus.key] = sub
                    end
                    AddCell(sub, cell, source, range)
                end
            end
        end
    end
    if sum.rawAll and type(cell.i) == "table" then
        for itemID, entry in pairs(cell.i) do
            if type(entry) == "table" then
                sum.rawAll[itemID] = (sum.rawAll[itemID] or 0) + (tonumber(entry[1]) or 0)
            end
        end
    end
    local talentInto = source.other and OtherPart(sum, source.id) or sum -- the raw cell's, before the filters
    AddTalent(talentInto.l, cell.l, 1, cell)
    AddBase(talentInto.lb, cell.c, cell.i, 1, true)
    local seconds, counted = tonumber(cell.t) or 0, tonumber(cell.c) or 0 -- before the water and bonus filters
    -- the seed too: a weighted cell's time may be pushed down to a second a cast; a cell without time keeps none
    if seconds > 0 and (source.other or source.seed) then
        seconds = math.max(seconds, MIN_CAST_SECONDS * (counted + (tonumber(cell.m) or 0)))
    end
    if tonumber(cell.px) and tonumber(cell.py) then
        sum.px, sum.py = sum.px + cell.px, sum.py + cell.py
        sum.n = sum.n + (tonumber(cell.c) or 0) + (tonumber(cell.m) or 0)
    end
    if sum.bonus ~= "all" then
        cell = ThroughBonus(cell, sum.bonus) -- the water filter does not combine with it (research R6)
    else
        if sum.water ~= "all" and type(cell.p) == "table" and tonumber(cell.p.m) == nil then
            sum.oldPool = true -- a pool part of an older build: its misses are not known (research R17)
        end
        cell = ThroughWater(cell, sum.water)
    end
    AddRanges(sum, cell, range)
    -- Who caught something here: a cell of misses only adds no player.
    if (tonumber(cell.c) or 0) > 0 then
        if source.seed then
            sum.seedK = math.max(sum.seedK, tonumber(cell.k) or 0)
        elseif source.id then
            sum.ids[source.id] = true
        end
    end
    local target = source.other and OtherPart(sum, source.id) or sum
    target.t, target.tc = target.t + seconds, target.tc + counted
    AddCounts(target, cell)
    if type(cell.a) == "table" then
        for areaID, n in pairs(cell.a) do
            target.a[areaID] = (target.a[areaID] or 0) + (tonumber(n) or 0)
        end
    end
    -- A seed cell weighted by the harvest carries its catches weighted by casts (x) and its raw catches (r); records
    -- never do (CleanCell).
    target.x = target.x + ((source.seed and tonumber(cell.x)) or tonumber(cell.c) or 0)
    if source.seed and tonumber(cell.r) then
        sum.seedUnweighted = sum.seedUnweighted + math.max(0, tonumber(cell.r) - (tonumber(cell.c) or 0))
    end
end

-- The own records: the live one and those a roll kept.
local function OwnRecords()
    local records = { OwnRecord() }
    for _, record in ipairs(records[1] and Frozen() or {}) do
        table.insert(records, record)
    end
    return records
end

-- What a source sums for a map. "all": the seed, the own record and, with sharing on, the other players'
-- records, each without its cells of game versions older than a reset of the map (after a patch that changed its
-- catch); "mine": the lifetime counts. A record's cells count for its ID in the player count. The filter's water
-- and camp bonus go along; a bonus filter other than "all" reads the water as "all" (research R6 of spec 020).
local function Sources(filter, mapID)
    local source, bonus = filter.source, filter.bonus or "all"
    local water = bonus == "all" and filter.water or "all"
    if source == "mine" then
        return { tables = { { cells = ns.db.shared.mine } }, water = water, bonus = bonus, mine = true,
            talent = filter.talent }
    end
    local reset = SeedField("resets")[mapID]
    local sources = { seed = { cells = Seed().cells, seed = true }, tables = {}, reset = reset,
        others = CountedOthers(), water = water, bonus = bonus, talent = filter.talent }
    for _, record in ipairs(OwnRecords()) do
        for build, cells in pairs(record.builds) do
            if type(cells) == "table" and not (reset and OlderBuild(build, reset)) then
                table.insert(sources.tables, { cells = cells, id = record.id })
            end
        end
    end
    return sources
end

local function AddOthers(sum, entries, reset)
    for entry in pairs(entries or {}) do
        if not (reset and OlderBuild(entry.src.build, reset)) then
            AddCell(sum, entry.cell, entry.src, entry.at.range)
        end
    end
end

-- An empty sum of a scope of these sources.
local function ScopeSum(sources)
    local sum = NewSum()
    sum.water, sum.bonus, sum.talent = sources.water, sources.bonus, sources.talent
    StartTagSums(sum, sources.mine)
    return sum
end

-- One cell of a map over the given skill ranges.
local function SumSpot(sources, mapID, ranges, cell)
    local sum = ScopeSum(sources)
    for _, range in ipairs(ranges) do
        local key = CatchDB.PlaceKey(mapID, range, cell)
        if sources.seed then
            AddCell(sum, sources.seed.cells[key], sources.seed, range)
        end
        for _, source in ipairs(sources.tables) do
            AddCell(sum, source.cells[key], source, range)
        end
        if sources.others then
            AddOthers(sum, sources.others.byKey[key], sources.reset)
        end
    end
    return sum
end

-- Contributions behind a sum, each at most once (specs/003-guild-group-sync/research.md R9): records of IDs
-- the seed never absorbed are other players for sure; those it absorbed may be among the seed's k, so they
-- only count above it.
local function Players(sum)
    local absorbed, known, fresh = SeedField("absorbed"), 0, 0
    for id in pairs(sum.ids) do
        if absorbed[id] then
            known = known + 1
        else
            fresh = fresh + 1
        end
    end
    return math.max(sum.seedK, known) + fresh
end

-- A whole map's sum in two steps, so that a walk (WalkMap) can take it in chunks: the raw cells behind it as a flat
-- list of cell, source and range, and the sum that takes them through AddCell.
local function MapEntries(sources, mapID, ranges)
    local list, own = {}, OwnIndex()
    local function Put(cell, source, range)
        if type(cell) == "table" then
            local n = #list
            list[n + 1], list[n + 2], list[n + 3] = cell, source, range
        end
    end
    for _, range in ipairs(ranges) do
        local prefix = MapRange(mapID, range)
        if sources.seed then
            for _, key in ipairs(SeedIndex(sources.seed.cells)[prefix] or {}) do
                Put(sources.seed.cells[key], sources.seed, range)
            end
        end
        for entry in pairs(sources.others and sources.others.byPrefix[prefix] or {}) do
            if not (sources.reset and OlderBuild(entry.src.build, sources.reset)) then
                Put(entry.cell, entry.src, entry.at.range)
            end
        end
        for key in pairs(own[prefix] or {}) do
            for _, source in ipairs(sources.tables) do
                Put(source.cells[key], source, range)
            end
        end
    end
    return list
end

local function SumMap(sources, mapID, ranges)
    local sum, list = ScopeSum(sources), MapEntries(sources, mapID, ranges)
    for i = 1, #list, 3 do
        AddCell(sum, list[i], list[i + 1], list[i + 2])
    end
    return sum
end

-- The cells of a map ("47", "x") with a cell in any source, in the given ranges.
local function MapCells(sources, mapID, ranges)
    local cells, own = {}, OwnIndex()
    local function Add(key)
        local cell = key:match(":([^:]+)$")
        if cell then
            cells[cell] = true
        end
    end
    for _, range in ipairs(ranges) do
        local prefix = MapRange(mapID, range)
        if sources.seed then
            for _, key in ipairs(SeedIndex(sources.seed.cells)[prefix] or {}) do
                Add(key)
            end
        end
        for entry in pairs(sources.others and sources.others.byPrefix[prefix] or {}) do
            Add(entry.place)
        end
        for key in pairs(own[prefix] or {}) do
            Add(key)
        end
    end
    return cells
end

-- Catches of a sum with every other player's part, unweighted.
-- The real catches: what the harvest's weights took off the seed's cells is added back (the little-data threshold).
local function RawCatches(sum)
    local catches = sum.c + sum.seedUnweighted
    for _, part in pairs(sum.parts) do
        catches = catches + part.c
    end
    return catches
end

-- What a contribution is capped by (research.md R7 of part 3): its catches for the chances and pieces, its casts for
-- the miss rate (so one with few catches and many misses holds no more of the miss rate than of the chances). The
-- casts include the ones cut short (spec 032): the weights stay those of 1.8.0.
local function Catches(cell)
    return cell.c
end

local function Casts(cell)
    return cell.x + cell.m
end

-- The weight factor of each other player's contribution (research.md R7 of part 3): from WEIGHT_FROM contributions
-- on, the largest ones by `amount` are capped one by one at T, where T is WEIGHT_SHARE of the weighted total; the
-- seed block and the own catch are not capped. At most four are capped: the fifth is never above the rest.
local function WeightFactors(sum, players, amount)
    local factors = {}
    if players < WEIGHT_FROM then
        return factors
    end
    local list, rest = {}, 0
    for id, part in pairs(sum.parts) do
        local value = amount(part)
        if value > 0 then
            table.insert(list, { id = id, c = value })
            rest = rest + value
        end
    end
    table.sort(list, function(a, b)
        if a.c ~= b.c then
            return a.c > b.c
        end
        return a.id < b.id
    end)
    local shares, base = 1 / WEIGHT_SHARE, amount(sum)
    local cap, capped = (base + rest) * WEIGHT_SHARE, 0
    for _, entry in ipairs(list) do
        if entry.c <= cap then
            break
        end
        capped, rest = capped + 1, rest - entry.c
        cap = (base + rest) / (shares - capped)
    end
    for _, entry in ipairs(list) do
        if entry.c > cap then
            factors[entry.id] = cap / entry.c
        end
    end
    return factors
end

-- What counts as a report of an item: a catch of it in an entry of another player's record, of a game version not
-- older than the map's reset. Adds the entry's contribution ID to ids[itemID] (itemID -> { ID -> true }).
local function AddReports(ids, entry, reset)
    local cell, src = entry.cell, entry.src
    if type(cell) == "table" and type(cell.i) == "table" and not (reset and OlderBuild(src.build, reset)) then
        for itemID, counts in pairs(cell.i) do
            if type(counts) == "table" and (tonumber(counts[1]) or 0) > 0 then
                ids[itemID] = ids[itemID] or {}
                ids[itemID][src.id] = true
            end
        end
        -- An item caught only as a Luremaster extra is reported too (spec 028): the talent's view lists it, and the
        -- auction scan prices it.
        for _, part in pairs(type(cell.l) == "table" and cell.l or {}) do
            for itemID, counts in pairs(type(part) == "table" and type(part.i) == "table" and part.i or {}) do
                if type(counts) == "table" and (tonumber(counts[2]) or 0) > 0 then
                    ids[itemID] = ids[itemID] or {}
                    ids[itemID][src.id] = true
                end
            end
        end
    end
end

-- Item ID -> the number of other players' contributions that report it anywhere on the map, in any range
-- (FR-014: an item neither the seed nor the own catch has is shown from NEW_ITEM_REPORTERS of them on). Kept until the
-- map's stamp moves; read only.
local reportersCache = {} -- mapID -> { stamp, reporters }
local NO_REPORTERS = {}

-- The entries Reporters counts: every other player's on the map.
local function ReportEntries(sources, mapID)
    local list = {}
    for range = 0, MAX_RANGE do
        for entry in pairs(sources.others.byPrefix[MapRange(mapID, range)] or {}) do
            list[#list + 1] = entry
        end
    end
    return list
end

local function KeepReporters(mapID, ids)
    local reporters = {}
    for itemID, set in pairs(ids) do
        reporters[itemID] = CountKeys(set)
    end
    reportersCache[mapID] = { stamp = CatchDB.MapStamp(mapID), reporters = reporters }
    return reporters
end

local function KeptReporters(mapID)
    local cached = reportersCache[mapID]
    return cached and cached.stamp == CatchDB.MapStamp(mapID) and cached.reporters or nil
end

local function Reporters(sources, mapID)
    if not sources.others then
        return NO_REPORTERS
    end
    local kept = KeptReporters(mapID)
    if kept then
        return kept
    end
    local ids = {}
    for _, entry in ipairs(ReportEntries(sources, mapID)) do
        AddReports(ids, entry, sources.reset)
    end
    return KeepReporters(mapID, ids)
end

local BuildView -- defined below; Tag builds the bonuses' views of the same scope with it

-- Whether the seed, or at least NEW_ITEM_REPORTERS players (the own catch one of them), hold the item under the bonus.
-- Never under the source "mine" or "none": the sum gathered no holders there.
local function Holds(sum, key, itemID)
    local byItem = sum.holders and sum.holders[key]
    local holder = byItem and byItem[itemID]
    if not holder then
        return false
    end
    return holder.seed == true or (holder.own and 1 or 0) + CountKeys(holder.ids or {}) >= NEW_ITEM_REPORTERS
end

-- An item's bonus with the numbers of a view under that bonus (entry: the item in it), or, without an entry, a known
-- item that has no data under its bonus.
local function BonusNumbers(key, entry, view)
    if not entry then
        return { key = key, littleData = true, catches = 0, players = 0 }
    end
    return { key = key, chance = entry.chance, baseChance = entry.baseChance, pieces = entry.pieces,
        talent = entry.talent, littleData = view.littleData, catches = view.catches, players = view.players }
end

local function Contains(list, value)
    for _, entry in ipairs(list) do
        if entry == value then
            return true
        end
    end
    return false
end

local function ItemsByID(view)
    local byID = {}
    for _, item in ipairs(view and view.items or {}) do
        byID[item.itemID] = item
    end
    return byID
end

-- The camp bonus tag of a view's items (data-model.md "A view item's bonus", research R7 of spec 020), from the sums
-- gathered in the same pass over the same scope: no other view is fetched. A known item carries its key in every
-- view; an item is tagged from the data when every raw catch of it in the scope lies under the bonus and the seed or
-- three players hold it so; the higher-ranked bonus wins in an "all" view. Untagged items keep their numbers.
local function Tag(view, sum, rules, scope)
    local bonus = sum.bonus
    if bonus == "all" then
        -- A bonus's view of the same scope, built only when an item asks for it.
        local subViews, subItems = {}, {}
        local function Sub(key)
            if subItems[key] == nil then
                subViews[key] = sum.subs[key] and BuildView(scope, sum.subs[key], rules)
                subItems[key] = ItemsByID(subViews[key])
            end
            return subViews[key], subItems[key]
        end
        for _, item in ipairs(view.items) do
            local known = Camp.KnownBonuses(item.itemID)
            if known then
                -- Of the bonuses that give it, the one under which it has the most catches here; without any, the
                -- lowest-ranked (the cheapest to get it with: decision 32).
                local best, bestView, bestEntry = known[1], nil, nil
                for _, key in ipairs(known) do
                    local subView, items = Sub(key)
                    local entry = items[item.itemID]
                    if entry and (not bestEntry or entry.catches > bestEntry.catches) then
                        best, bestView, bestEntry = key, subView, entry
                    end
                end
                item.bonus = BonusNumbers(best, bestEntry, bestView)
                item.bonus.several = #known > 1 or nil
            else
                for i = #BONUSES, 1, -1 do
                    local key = BONUSES[i].key
                    if Holds(sum, key, item.itemID) then
                        local subView, items = Sub(key)
                        local entry = items[item.itemID]
                        if entry and entry.catches == item.catches then
                            item.bonus = BonusNumbers(key, entry, subView)
                            break
                        end
                    end
                end
            end
        end
        return
    end
    for _, item in ipairs(view.items) do
        local known = Camp.KnownBonuses(item.itemID)
        local several = known and #known > 1 or nil
        if known and Contains(known, bonus) then
            item.bonus = BonusNumbers(bonus, item, view)
            item.bonus.several = several
        elseif known then
            item.bonus = { key = known[1], plain = true, several = several }
        elseif sum.rawAll and item.catches == (sum.rawAll[item.itemID] or 0) and Holds(sum, bonus, item.itemID) then
            item.bonus = BonusNumbers(bonus, item, view)
        end
    end
end

-- The miss rate's numbers of a sum: its misses and casts weighted by casts (research.md R7 of part 3), and its raw
-- casts (the threshold of spec 021's missLittleData: real catches and misses, every player's part). The casts cut
-- short (u, spec 032) are left out of both: honest misses m - u out of x + m - u; the weights stay on Casts (x + m),
-- as every client and the harvest computed them before (FR-011).
local function MissNumbers(sum)
    local castFactors = WeightFactors(sum, Players(sum), Casts)
    local misses, casts = sum.m - sum.u, Casts(sum) - sum.u
    local rawMisses = sum.m - sum.u
    for id, part in pairs(sum.parts) do
        local factor = castFactors[id] or 1
        misses, casts = misses + (part.m - part.u) * factor, casts + (Casts(part) - part.u) * factor
        rawMisses = rawMisses + part.m - part.u
    end
    return misses, casts, RawCatches(sum) + rawMisses
end

-- The items of a sum and its parts as BuildView adds them up: item ID -> raw catches, weighted catches and weighted
-- pieces. Cleared and filled for each view, which copies what it keeps.
local rawCatches, weightedCatches, weightedPieces = {}, {}, {}

local function AddItems(items, factor)
    for itemID, entry in pairs(items) do
        rawCatches[itemID] = (rawCatches[itemID] or 0) + entry[1]
        weightedCatches[itemID] = (weightedCatches[itemID] or 0) + entry[1] * factor
        weightedPieces[itemID] = (weightedPieces[itemID] or 0) + entry[2] * factor
    end
end

-- A contribution's catches before the water and camp bonus filters.
local function UnfilteredCatches(part)
    return part.tc
end

-- rules: { mine = source "mine" (every item shown), reporters = Reporters(...) }. missSum: the sum the miss rate comes
-- from (the chosen skill range alone, spec 021 research R3); without it the view has no miss rate (the catalog's).
function BuildView(scope, sum, rules, missSum)
    local players = Players(sum)
    local factors, castFactors = WeightFactors(sum, players, Catches), WeightFactors(sum, players, Casts)
    wipe(rawCatches)
    wipe(weightedCatches)
    wipe(weightedPieces)
    AddItems(sum.i, 1)
    local shownCatches, misses = sum.c, sum.m - sum.u
    for id, part in pairs(sum.parts) do
        local factor = factors[id] or 1
        AddItems(part.i, factor)
        shownCatches, misses = shownCatches + part.c * factor, misses + part.m - part.u
    end
    local seed, own, reporters = SeedItems(), OwnItems(), rules.reporters
    local items = {}
    for itemID, weighted in pairs(weightedCatches) do
        local catches = rawCatches[itemID]
        local shown = rules.mine or seed[itemID] or own[itemID] or (reporters[itemID] or 0) >= NEW_ITEM_REPORTERS
        if catches > 0 and weighted > 0 and shown then
            table.insert(items, { itemID = itemID, catches = catches,
                chance = shownCatches > 0 and weighted / shownCatches or 0,
                pieces = weightedPieces[itemID] / weighted, reporters = reporters[itemID] or 0,
                inSeed = seed[itemID] == true, ranges = sum.ranges[itemID] })
        end
    end
    -- The weights of the numbers taken before the water and bonus filters: a record with no catch under a filter is
    -- capped all the same.
    local unfilteredFactors = WeightFactors(sum, players, UnfilteredCatches)
    -- The Luremaster part (spec 028, research P13): each listed item's extras per catch of every rank with data, from
    -- the scope's l (another player's weighted as its catches). A proc is a second roll of the water's loot, so an
    -- item's extras follow its base chance: they are measured against the item's base in the cells that hold the
    -- rank (bi / bc) and scaled to its base in the whole scope (lb), both before the water and camp filters, so one
    -- rate serves every filter and the extras seen at one rich spot do not raise a whole zone by as much. An item
    -- without a base there keeps its extras as measured, and one with fewer than MIN_TALENT_BASE base catches there
    -- is never scaled up (a ratio of two small counts). With the switch on a rank, its extras join the shown
    -- chance and pieces (the base kept in baseChance / basePieces), and an item only in l joins the list with its raw
    -- extra catches as its catches (as a listed item's are raw). Another player's l is cell-wide, so its weight comes
    -- from its catches before the water and camp filters (tc), as the time's does.
    local talentSum, talentRaw, scopeBase = {}, {}, { c = 0, i = {} }
    AddTalent(talentSum, sum.l)
    AddTalent(talentRaw, sum.l)
    AddBase(scopeBase, sum.lb.c, sum.lb.i)
    for id, part in pairs(sum.parts) do
        AddTalent(talentSum, part.l, unfilteredFactors[id])
        AddTalent(talentRaw, part.l)
        AddBase(scopeBase, part.lb.c, part.lb.i, unfilteredFactors[id])
    end
    local talents, rawTalents = {}, {}
    for key, part in pairs(talentSum) do
        local rank = tonumber(key)
        if rank and part.c > 0 then
            talents[rank], rawTalents[rank] = part, talentRaw[key]
        end
    end
    if next(talents) then
        local byID = {}
        for _, item in ipairs(items) do
            byID[item.itemID] = item
        end
        local chosen = sum.talent and talents[sum.talent]
        for itemID, extra in pairs(chosen and chosen.i or {}) do
            local shown = rules.mine or seed[itemID] or own[itemID] or (reporters[itemID] or 0) >= NEW_ITEM_REPORTERS
            if not byID[itemID] and shown and extra[1] > 0 then
                byID[itemID] = { itemID = itemID, catches = rawTalents[sum.talent].i[itemID][1], chance = 0,
                    pieces = 0, reporters = reporters[itemID] or 0, inSeed = seed[itemID] == true,
                    ranges = sum.ranges[itemID] }
                table.insert(items, byID[itemID])
            end
        end
        for rank, part in pairs(talents) do
            for itemID, extra in pairs(part.i) do
                local item = byID[itemID]
                if item then
                    local seenCatches = part.bi[itemID] or 0
                    local seen = part.bc > 0 and seenCatches / part.bc or 0
                    local here = scopeBase.c > 0 and (scopeBase.i[itemID] or 0) / scopeBase.c or 0
                    local scale = seen > 0 and here / seen or 1
                    if seenCatches < MIN_TALENT_BASE then
                        scale = math.min(scale, 1)
                    end
                    item.talent = item.talent or {}
                    item.talent[rank] = { chance = extra[1] / part.c * scale, perCatch = extra[2] / part.c * scale }
                end
            end
        end
        for _, item in ipairs(chosen and items or {}) do
            local extra = item.talent and item.talent[sum.talent]
            if extra then
                item.baseChance, item.basePieces = item.chance, item.pieces
                -- At most 1: a water filter's chance comes from its sample, the talent's from the scope before it.
                local chance = math.min(1, item.chance + extra.chance)
                if chance > 0 then
                    item.pieces = (item.chance * item.pieces + extra.perCatch) / chance
                end
                item.chance = chance
            end
        end
    end
    table.sort(items, function(a, b)
        if a.catches ~= b.catches then
            return a.catches > b.catches
        end
        return a.itemID < b.itemID
    end)
    -- The subzone with the most casts, other players' parts scaled like their casts; ties to the lower ID.
    local areas, area = {}, nil
    for areaID, n in pairs(sum.a) do
        areas[areaID] = n
    end
    for id, part in pairs(sum.parts) do
        for areaID, n in pairs(part.a) do
            areas[areaID] = (areas[areaID] or 0) + n * (castFactors[id] or 1)
        end
    end
    for areaID, n in pairs(areas) do
        if n > 0 and (not area or n > areas[area] or (n == areas[area] and areaID < area)) then
            area = areaID
        end
    end
    -- Another player caught something here: an ID with catches that has a part (only other players' records do).
    local others = false
    for id in pairs(sum.ids) do
        others = others or sum.parts[id] ~= nil
    end
    local catches = RawCatches(sum)
    local seconds, counted = sum.t, sum.tc
    for id, part in pairs(sum.parts) do
        local factor = unfilteredFactors[id] or 1
        seconds, counted = seconds + part.t * factor, counted + part.tc * factor
    end
    local view = { scope = scope, area = area, littleData = catches < LITTLE_DATA, catches = catches,
        misses = misses, items = items, players = players, others = others,
        point = sum.n > 0 and { x = sum.px / sum.n / 1000, y = sum.py / sum.n / 1000 } or nil,
        seconds = seconds, catchesPerHour = seconds > 0 and 3600 * counted / seconds or nil }
    -- A water filter's miss rate (spec 040, research R17) only when every pool part of the scope knows its misses. A
    -- camp bonus part has its misses, so the miss rate stays under a bonus filter (spec 020): missSum passed the same
    -- filter.
    if missSum and ((sum.water or "all") == "all" or not missSum.oldPool) then
        local missed, casts, rawCasts = MissNumbers(missSum)
        view.missRate = casts > 0 and missed / casts or 0
        view.missLittleData = rawCasts < LITTLE_DATA
    end
    if sum.tagged then
        Tag(view, sum, rules, scope)
    end
    return view
end

-- The ranges a filter sums: a range r sums every range from 0 to r, since more skill never undoes what less skill
-- catches; "all" (and a stray MAX_RANGE) every range (specs/021-cumulative-skill-filter, research R1 and R2).
local UP_TO = {}
for range = 0, MAX_RANGE - 1 do
    UP_TO[range] = {}
    for lower = 0, range do
        UP_TO[range][lower + 1] = lower
    end
end

local function Ranges(filter)
    return UP_TO[filter.range] or CatchDB.RANGES
end

-- The one range the miss rate comes from: the chosen range itself, 300+ for "all" (spec 021 research R3): lower skill
-- misses more, so a summed miss rate would show a skilled player the misses of beginners.
local function MissRange(filter)
    return UP_TO[filter.range] and filter.range or MAX_RANGE
end

-- "<range>|<source>|<water>|<bonus>|<talent>": a filter as the view caches (and the catalog, Catalog.lua) key it; a
-- missing water or bonus reads as "all", a missing talent (the Luremaster switch off, spec 028) as "-".
function CatchDB.FilterKey(filter)
    return tostring(filter.range) .. "|" .. filter.source .. "|" .. (filter.water or "all") .. "|"
        .. (filter.bonus or "all") .. "|" .. (filter.talent and tostring(filter.talent) or "-")
end

-- The camp bonus keys in rank order, for the menus (spec 020).
function CatchDB.BonusKeys()
    local keys = {}
    for i, bonus in ipairs(BONUSES) do
        keys[i] = bonus.key
    end
    return keys
end
local FilterKey = CatchDB.FilterKey

local cache, cacheVersion = {}, nil

local function MapRules(sources, mapID, filter)
    return { mine = filter.source == "mine", reporters = Reporters(sources, mapID) }
end

-- What a place gives (contracts/catchdb-api.md): the spot, or the whole map when the spot has fewer than
-- LITTLE_DATA catches. filter = { range = 0..3 or "all", source = "all" or "mine" }; a range sums the ranges 0 to it
-- (spec 021). A view is
-- { scope = "spot" | "map" | "none", littleData, catches, misses, missRate, players, others (another player's catch
-- is in the sum),
-- items = { { itemID, catches, chance, pieces, reporters, inSeed } } }: catches is the real sum (a seed cell the
-- harvest weighted gives its raw catches, r); misses and the items' catches are summed unweighted, but a weighted
-- seed cell holds them weighted; chance, pieces and missRate come from the sums weighted by research.md R7 of part 3;
-- missRate and missLittleData (fewer than LITTLE_DATA casts) come from the chosen range alone at the view's scope
-- (300+ for "all"; spec 021), and only Query's views carry them, not QueryMap's or QueryCells'; an item neither the
-- seed nor
-- the own catch has needs NEW_ITEM_REPORTERS other contributions on the map (FR-014); players is a lower bound where
-- the seed cannot tell (specs/003-guild-group-sync/research.md R9).
function CatchDB.Query(mapID, cell, filter)
    if cacheVersion ~= P.version then
        wipe(cache)
        cacheVersion = P.version
    end
    local cacheKey = mapID .. "|" .. cell .. "|" .. FilterKey(filter)
    if cache[cacheKey] then
        return cache[cacheKey]
    end
    local ranges = Ranges(filter)
    local sources = Sources(filter, mapID)
    local rules = MapRules(sources, mapID, filter)
    -- The miss rate's sum: the chosen range alone at the scope of the list (spec 021 research R3); range 0 is the
    -- list's own sum.
    local missRange = MissRange(filter)
    local spot = SumSpot(sources, mapID, ranges, cell)
    local view
    if RawCatches(spot) >= LITTLE_DATA then
        local missSum = missRange == 0 and spot or SumSpot(sources, mapID, { missRange }, cell)
        view = BuildView("spot", spot, rules, missSum)
        view.cell = cell
    else
        local map = SumMap(sources, mapID, ranges)
        local missSum = missRange == 0 and map or SumMap(sources, mapID, { missRange })
        view = BuildView(RawCatches(map) > 0 and "map" or "none", map, rules, missSum) -- "none": nothing caught
    end
    cache[cacheKey] = view
    return view
end

local KEEP_FILTERS = 5 -- the filters whose map views are kept: the latest used
local usedFilters = {} -- their keys, the latest used last

-- The kept views of a filter ("<kind>|<mapID>" -> { stamp, value }); a filter too many drops the one used longest ago.
local function ViewsOf(filter)
    local key = FilterKey(filter)
    if usedFilters[#usedFilters] ~= key then
        for i, used in ipairs(usedFilters) do
            if used == key then
                table.remove(usedFilters, i)
                break
            end
        end
        table.insert(usedFilters, key)
        if #usedFilters > KEEP_FILTERS then
            mapCache[table.remove(usedFilters, 1)] = nil
        end
    end
    mapCache[key] = mapCache[key] or {}
    return mapCache[key]
end

-- value of build(), cached until the map's stamp moves.
local function ByStamp(kind, mapID, filter, build)
    local key, stamp = kind .. "|" .. mapID, CatchDB.MapStamp(mapID)
    local entry = ViewsOf(filter)[key]
    if not (entry and entry.stamp == stamp) then
        entry = { stamp = stamp, value = build() }
        ViewsOf(filter)[key] = entry
    end
    return entry.value
end

-- A map's view prepared in chunks (spec 044): one map with many players is some 20 ms of sums, too long for one frame.
-- The caller holds the walk, steps it until StepWalk returns false and hands it to QueryMap. A walk follows the map's
-- stamp: when the data moved between two chunks it starts again, WALK_STARTS times at most.
local WALK_UNITS = 120 -- a chunk's work: an entry of the reporters is one unit,
local CELL_UNITS = 4 -- a cell of the sum about four
local WALK_STARTS = 3

local function StartWalk(walk)
    walk.starts, walk.stamp = walk.starts + 1, CatchDB.MapStamp(walk.mapID)
    walk.sources = Sources(walk.filter, walk.mapID)
    walk.cells, walk.cellAt = MapEntries(walk.sources, walk.mapID, Ranges(walk.filter)), 0
    walk.sum = ScopeSum(walk.sources)
    walk.reports, walk.reportAt, walk.ids = {}, 0, {}
    if walk.sources.others and not KeptReporters(walk.mapID) then
        walk.reports = ReportEntries(walk.sources, walk.mapID)
    end
end

function CatchDB.WalkMap(mapID, filter)
    return { mapID = mapID, filter = filter, key = FilterKey(filter), starts = 0 }
end

-- One chunk; true while more is left. False without a sum when the map's view is kept already or its data never stood
-- still: QueryMap then answers by itself.
function CatchDB.StepWalk(walk)
    local stamp = CatchDB.MapStamp(walk.mapID)
    if walk.stamp ~= stamp then
        local kept = mapCache[walk.key] and mapCache[walk.key]["map|" .. walk.mapID]
        if walk.starts == WALK_STARTS or (kept and kept.stamp == stamp) then
            return false
        end
        StartWalk(walk)
    end
    local units, cells, reports = WALK_UNITS, walk.cells, walk.reports
    while units > 0 and walk.cellAt < #cells do
        local i = walk.cellAt
        AddCell(walk.sum, cells[i + 1], cells[i + 2], cells[i + 3])
        walk.cellAt, units = i + 3, units - CELL_UNITS
    end
    while units > 0 and walk.reportAt < #reports do
        walk.reportAt, units = walk.reportAt + 1, units - 1
        AddReports(walk.ids, reports[walk.reportAt], walk.sources.reset)
    end
    if walk.cellAt < #cells or walk.reportAt < #reports then
        return true
    end
    if reports[1] then
        KeepReporters(walk.mapID, walk.ids)
    end
    walk.done = true
    return false
end

-- The whole map's view (Query's shape, scope "map" or "none" when nothing was caught), without the spot: the
-- catalog's zone rows and the tooltips (specs/005-catch-catalog/contracts/api.md). walk: a finished walk of the same
-- map and filter (WalkMap), whose sum is used while the map's stamp is still the walk's; else all is summed here.
function CatchDB.QueryMap(mapID, filter, walk)
    return ByStamp("map", mapID, filter, function()
        local walked = walk and walk.done and walk.mapID == mapID and walk.key == FilterKey(filter)
            and walk.stamp == CatchDB.MapStamp(mapID)
        local sources = walked and walk.sources or Sources(filter, mapID)
        local map = walked and walk.sum or SumMap(sources, mapID, Ranges(filter))
        return BuildView(RawCatches(map) > 0 and "map" or "none", map, MapRules(sources, mapID, filter))
    end)
end

-- One spot view per cell of the map with catches under the filter, sorted by cell: the catalog's spot rows. Each
-- carries cell and, with positions, point.
function CatchDB.QueryCells(mapID, filter)
    return ByStamp("cells", mapID, filter, function()
        local sources, ranges = Sources(filter, mapID), Ranges(filter)
        local rules, views = MapRules(sources, mapID, filter), {}
        for cell in pairs(MapCells(sources, mapID, ranges)) do
            local sum = SumSpot(sources, mapID, ranges, cell)
            if RawCatches(sum) > 0 then
                local view = BuildView("spot", sum, rules)
                view.cell = cell
                table.insert(views, view)
            end
        end
        table.sort(views, function(a, b) return a.cell < b.cell end)
        return views
    end)
end

local mapLists = {} -- source -> { version, list }: CatchDB.Maps

-- The map IDs with any cell under the filter's source, sorted: the seed's, the own tables' and, with sharing on,
-- the other players'; for "mine" those of shared.mine. Kept until a stamp moves; read only.
function CatchDB.Maps(filter)
    local kept = mapLists[filter.source]
    if kept and kept.version == CatchDB.GetStampVersion() then
        return kept.list
    end
    local set, list = {}, {}
    local function Add(key)
        local mapID = KeyMapID(key)
        if mapID then
            set[mapID] = true
        end
    end
    if filter.source == "mine" then
        for key in pairs(ns.db.shared.mine) do
            Add(key)
        end
    else
        for prefix in pairs(SeedIndex(Seed().cells)) do
            Add(prefix)
        end
        for prefix in pairs(OwnIndex()) do
            Add(prefix)
        end
        for prefix in pairs(CountedOthers().byPrefix) do
            Add(prefix)
        end
    end
    for mapID in pairs(set) do
        table.insert(list, mapID)
    end
    table.sort(list)
    mapLists[filter.source] = { version = CatchDB.GetStampVersion(), list = list }
    return list
end

-- Calls fn(cells) for every held cell table until it returns true: the seed, the own counts and every record's builds
-- (with sharingOnly, other players' records only while sharing is on or when imported, spec 027: the views read them
-- only then; the own records, the live one and those a roll kept, always).
local function EachHeldCells(fn, sharingOnly)
    if fn(Seed().cells) or fn(ns.db.shared.mine) then
        return
    end
    local myID, sharing = ns.db.shared.myID, ns.Share.IsEnabled()
    for unit, record in pairs(ns.db.shared.records) do
        if (sharing or not sharingOnly or unit == myID or P.IsOwnKey(unit) or ns.Share.IsImported(unit))
            and type(record) == "table"
            and type(record.builds) == "table" then
            for _, cells in pairs(record.builds) do
                if fn(cells) then
                    return
                end
            end
        end
    end
end

-- True once any held cell has a pool part with a catch or a miss (research R5; spec 040): the "Water" filter shows
-- only then. A false answer is kept until the stored data changes (SHARED_DATA_CHANGED) or an own pool cast writes a
-- part (CatchDB.lua, PoolPart).
local function AnyPool(cells)
    for _, cell in pairs(type(cells) == "table" and cells or {}) do
        if type(cell) == "table" and type(cell.p) == "table"
            and ((tonumber(cell.p.c) or 0) > 0 or (tonumber(cell.p.m) or 0) > 0) then
            return true
        end
    end
    return false
end

function CatchDB.HasPoolData()
    if P.poolData == nil then
        P.poolData = false
        EachHeldCells(function(cells)
            P.poolData = AnyPool(cells)
            return P.poolData
        end)
    end
    return P.poolData
end

-- True once a held cell has a camp bonus part of the bonus `key` (any bonus without one; specs/020-camp-buffs,
-- FR-024): the seed, the own counts, the own records and, while sharing is on or when imported, other players'
-- records; a part of a bit
-- this version does not know counts for nothing. The "Camp bonus" button shows only then. P.bonusData keeps the union
-- of every held part's mask; dropped at ADDON_LOADED, on every SHARED_DATA_CHANGED (a record with the only part may
-- leave: FR-027) and when the own catch makes a new part (CatchDB.lua).
function CatchDB.HasBonusData(key)
    if P.bonusData == nil then
        -- The walk stops once every known bonus has a part (it helps only once both have data); the answer is
        -- recomputed after every data change.
        local bits, every = 0, 0
        for _, bonus in ipairs(BONUSES) do
            every = every + bonus.bit
        end
        EachHeldCells(function(cells)
            for _, cell in pairs(type(cells) == "table" and cells or {}) do
                local parts = type(cell) == "table" and Parts(cell)
                if parts then
                    bits = OrMasks(bits, PartsUnion(parts))
                    if bits == every then
                        return true
                    end
                end
            end
        end, true)
        P.bonusData = bits
    end
    if key == nil then
        return P.bonusData > 0
    end
    return Camp.HasBit(P.bonusData, key)
end

-- True once a counted cell holds the Luremaster part of the rank with catches (spec 028, research P13): the
-- "Luremaster" button offers the rank only then, as the "Camp bonus" button offers a bonus. P.talentData keeps the
-- ranks found; dropped where P.bonusData is (ADDON_LOADED, SHARED_DATA_CHANGED, a new part of the own catch).
function CatchDB.HasTalentData(rank)
    if P.talentData == nil then
        local found, count = {}, 0
        EachHeldCells(function(cells)
            for _, cell in pairs(type(cells) == "table" and cells or {}) do
                for key, part in pairs(type(cell) == "table" and type(cell.l) == "table" and cell.l or {}) do
                    local r = tonumber(key)
                    if r and not found[r] and type(part) == "table" and (tonumber(part.c) or 0) > 0 then
                        found[r], count = true, count + 1
                    end
                end
            end
            return count >= ns.GameData.Luremaster.maxRank
        end, true)
        P.talentData = found
    end
    return P.talentData[rank] == true
end

-- The own Luremaster part (spec 028), English, for the debug report: "talent part (own): rank 1 = 3 cells, 120
-- catches, 30 extra pieces", or "none".
function CatchDB.DescribeTalentData()
    local ranks = {}
    for _, cell in pairs(ns.db.shared.mine) do
        for key, part in pairs(type(cell) == "table" and type(cell.l) == "table" and cell.l or {}) do
            if type(part) == "table" then
                local total = ranks[key] or { cells = 0, c = 0, pieces = 0 }
                ranks[key] = total
                total.cells, total.c = total.cells + 1, total.c + (tonumber(part.c) or 0)
                for _, entry in pairs(type(part.i) == "table" and part.i or {}) do
                    total.pieces = total.pieces + (type(entry) == "table" and tonumber(entry[2]) or 0)
                end
            end
        end
    end
    local texts = {}
    for _, key in ipairs({ "1", "2" }) do
        local total = ranks[key]
        if total then
            table.insert(texts, ("rank %s = %d cells, %d catches, %d extra pieces"):format(key, total.cells,
                math.floor(total.c), math.floor(total.pieces)))
        end
    end
    return "talent part (own): " .. (#texts > 0 and table.concat(texts, ", ") or "none")
end

-- The seed's cell of a place key, or nil (the eviction order of Share.lua weighs records by it).
function CatchDB.SeedCell(key)
    local cell = Seed().cells[key]
    return type(cell) == "table" and cell or nil
end

function CatchDB.SeedInfo()
    return SeedEpoch(), CountKeys(Seed().cells)
end

-- False when the bundled seed is missing, malformed or has no places.
function CatchDB.HasSeed()
    return next(Seed().cells) ~= nil
end

-- The own counts of each camp bonus part of a place (spec 020, FR-038), English, for the debug report: "bonus parts
-- here: 1 = 12 catches / 3 misses, 3 = ..." by mask, or "none".
function CatchDB.DescribeBonusParts(placeKey)
    local cell = placeKey and ns.db.shared.mine[placeKey]
    local parts = type(cell) == "table" and Parts(cell)
    local keys = {}
    for key in pairs(parts or {}) do
        table.insert(keys, key)
    end
    table.sort(keys, function(a, b) return (tonumber(a) or 0) < (tonumber(b) or 0) end)
    local texts = {}
    for _, key in ipairs(keys) do
        local part = parts[key]
        local text = ("%s = %d catches / %d misses"):format(key, math.floor(tonumber(part.c) or 0),
            math.floor(tonumber(part.m) or 0))
        local cut = math.floor(tonumber(part.u) or 0) -- the casts cut short among the misses (spec 032)
        table.insert(texts, cut > 0 and ("%s / %d cut"):format(text, cut) or text)
    end
    return "bonus parts here: " .. (#texts > 0 and table.concat(texts, ", ") or "none")
end

-- Lines for /okf debug; never the anonymous ID (the report goes into public bug reports).
function CatchDB.Describe()
    local lines = {}
    table.insert(lines, ("seed epoch %d, %d places"):format(CatchDB.SeedInfo()))
    table.insert(lines, ("own places %d"):format(CountKeys(ns.db.shared.mine)))
    local mapID, range, cell = CatchDB.GetCurrentPlace()
    local placeKey = mapID and CatchDB.PlaceKey(mapID, range, cell)
    table.insert(lines, "current place " .. (placeKey or "none"))
    table.insert(lines, CatchDB.DescribeBonusParts(placeKey))
    table.insert(lines, "game version key " .. BuildKey())
    return lines
end

-- The items the auction scan searches beyond the own catches (Catch/Auction.lua, specs/018-auction-scan): the
-- bundled database's items and the items of other players' counted records (CountedOthers) that the catalog
-- shows: one the own catch has, or one NEW_ITEM_REPORTERS other contributions report on one map (FR-014), so a
-- single forged record cannot add an item. A report counts as in Reporters (AddReports). Two sets itemID -> true;
-- the first is the seed's own table: callers never write.
function CatchDB.ScanItems()
    local others = {}
    do
        local own, byMap = OwnItems(), {} -- byMap: mapID -> itemID -> { record ID -> true }
        local resets = SeedField("resets")
        for _, entries in pairs(CountedOthers().byRecord) do
            for _, entry in ipairs(entries) do
                local mapID = entry.at.mapID
                byMap[mapID] = byMap[mapID] or {}
                AddReports(byMap[mapID], entry, resets[mapID])
            end
        end
        for _, items in pairs(byMap) do
            for itemID, ids in pairs(items) do
                if own[itemID] or CountKeys(ids) >= NEW_ITEM_REPORTERS then
                    others[itemID] = true
                end
            end
        end
    end
    return SeedItems(), others
end

ns.Auction.SetItemSource(CatchDB.ScanItems)

---------------------------------------------------------------------------
-- For the best places' pools tag and the Extravaganza's contest map (spec 025, research R17)
---------------------------------------------------------------------------
-- Calls fn(cell, place, id) for every counted cell of a map in the own records and the other players', of game
-- versions not older than the map's reset.
local function EachRecordCell(mapID, fn)
    local reset = SeedField("resets")[mapID]
    local ownIndex, others, records = OwnIndex(), CountedOthers().byPrefix, OwnRecords()
    for range = 0, MAX_RANGE do
        local prefix = MapRange(mapID, range)
        for place in pairs(ownIndex[prefix] or {}) do
            for _, record in ipairs(records) do
                for build, cells in pairs(record.builds) do
                    local cell = type(cells) == "table" and cells[place]
                    if type(cell) == "table" and not (reset and OlderBuild(build, reset)) then
                        fn(cell, place, record.id)
                    end
                end
            end
        end
        for entry in pairs(others[prefix] or {}) do
            if type(entry.cell) == "table" and not (reset and OlderBuild(entry.src.build, reset)) then
                fn(entry.cell, entry.place, entry.src.id)
            end
        end
    end
end

-- The cells of a map ({ [cell] = true }, the digits of a place key or "x") where the counted data (the seed, the own
-- records, CountedOthers) holds pool catches (p.c > 0) in any skill range: the best places' pools tag (spec 040,
-- research R21). Cached per map and MapStamp.
local poolPlaces = {} -- mapID -> { stamp, cells }

function CatchDB.PoolPlaces(mapID)
    local stamp = CatchDB.MapStamp(mapID)
    local cached = poolPlaces[mapID]
    if cached and cached.stamp == stamp then
        return cached.cells
    end
    local found, seedCells = {}, Seed().cells
    local function Add(cell, place)
        if type(cell) == "table" and type(cell.p) == "table" and (tonumber(cell.p.c) or 0) > 0 then
            local digits = place:match("^%d+:%d+:(.+)$")
            if digits then
                found[digits] = true
            end
        end
    end
    for range = 0, MAX_RANGE do
        for _, place in ipairs(SeedIndex(seedCells)[MapRange(mapID, range)] or {}) do
            Add(seedCells[place], place)
        end
    end
    EachRecordCell(mapID, Add)
    poolPlaces[mapID] = { stamp = stamp, cells = found }
    return found
end

-- Calls fn(cells, id, inSeed, own) once per player whose records the views count on `mapID`: each other player with
-- counted records (CountedOthers: sharing on, or imported; the units the seed absorbed left out), and the own ID (the
-- live record and those a roll kept). `cells` is a list of that player's cells on the map, of game versions not older
-- than the map's reset; inSeed is true when the seed already holds an older epoch of that player (the views count such
-- a player only above the seed's own count, as Players does); own is true for the character's own ID (never capped).
-- Contest/ reads per-player cells only through this (CatchDB.private stays inside the folder).
function CatchDB.EachCountedRecord(mapID, fn)
    if not ns.db then
        return
    end
    local byID = {}
    EachRecordCell(mapID, function(cell, _, id)
        byID[id] = byID[id] or {}
        table.insert(byID[id], cell)
    end)
    local absorbed, ownID = SeedField("absorbed"), ns.db.shared.myID
    for id, cells in pairs(byID) do
        fn(cells, id, absorbed[id] ~= nil, id == ownID)
    end
end

-- The sum of the other players' amounts (id -> number) with the views' cap (WeightFactors): from WEIGHT_FROM players on
-- (`players`: all of them, the own and the seed's included; default the amounts' count) none carries more than
-- WEIGHT_SHARE of the whole, `base` (the seed's and the own amount, never capped, as in the views) included.
function CatchDB.CappedSum(amounts, base, players)
    if not players then
        players = 0
        for _, value in pairs(amounts) do
            players = players + (value > 0 and 1 or 0)
        end
    end
    local factors = WeightFactors({ parts = amounts, base = base or 0 }, players, function(value)
        if type(value) == "table" then
            return value.base
        end
        return type(value) == "number" and value or 0
    end)
    local total = 0
    for id, value in pairs(amounts) do
        total = total + value * (factors[id] or 1)
    end
    return total
end
