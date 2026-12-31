-- BestPlaces: the zones worth fishing for gold (specs/024-best-places). Gold per hour is the value of one catch (the
-- shown kinds' items, chance x pieces x price) times the catches per hour of the place's raw cells (research R1); a
-- group sums its value and time, never averages rates (R2). The top 10 zones with at least 50 catches that pass the
-- filters; a zone opens into its subzones and spots (Catalog.GroupSpots). Levels (GameData.ZoneLevels, V75) and
-- factions (GameData.ZoneFactions, spec 026) come from tables, continents from the game's map data (V76); Safe for me
-- hides zones too high and the other faction's zones. No frames: the tab polls GetVersion on the window's tick. Its
-- one message is a setting's: SETTINGS_CHANGED("bestPlaces") from SetSafe and SetContinent.
local _, ns = ...

local BestPlaces = {}
ns.BestPlaces = BestPlaces

local TOP_ZONES = 10 -- the zones the tab lists
local TOP_ITEMS = 5 -- the items a row's tooltip names
local LEVEL_MARGIN = 3 -- Safe for me hides a zone whose lowest level is above the character's by more than this
BestPlaces.UNPRICED_MARK = 0.25 -- from this share of the catch without a price the gold carries a "*"
local SYNC_MAPS = 4 -- up to this many maps are computed by the read that needs them; more go to the job
local CONTINENTS = { "all", "kalimdor", "eastern" } -- the Continent menu's values, in order
BestPlaces.CONTINENTS = CONTINENTS

local version = 0
local generation = 0 -- moves with anything that changes every zone's numbers: the kinds and the prices

local function Bump()
    version = version + 1
end

-- Grows whenever the ranking may have changed: the tab redraws when it moves.
function BestPlaces.GetVersion()
    return version
end

local function Invalidate()
    generation = generation + 1
    Bump()
end

-- What changes every zone's numbers: the prices (a scan, Auctionator, the two price switches of the settings, which
-- fire only their SETTINGS_CHANGED) and the kinds. Safe for me, the continent and the character's level and faction
-- only filter the list when it is read: they redraw without a recount (the level a second later: UnitLevel may still
-- give the old one during PLAYER_LEVEL_UP, as Fishing/Skill.lua notes).
local INVALIDATING = { hiddenKinds = true, auctionPrices = true, auctionatorPrices = true }

ns.On("PRICES_CHANGED", Invalidate)
ns.On("SETTINGS_CHANGED", function(key)
    if INVALIDATING[key] then
        Invalidate()
    elseif key == "bestPlaces" then
        Bump()
    end
end)
ns.RegisterEvent("PLAYER_LEVEL_UP", function() C_Timer.After(1, Bump) end)

-- An item's vendor price is 0 until the client loads it: when an item counted without a price loads, the numbers move
-- once, a moment later for a burst (as Prices does with its notices). Other items the game loads change nothing.
local ITEM_INFO_DELAY = 0.5
local itemInfoPending = false
local unpricedSeen = {} -- item ID -> true: counted with no price
local loadedAtZero = {} -- item ID -> true: its info came and it still has no price (a quest item, a trophy)
ns.RegisterEvent("GET_ITEM_INFO_RECEIVED", function(_, itemID, success)
    if not (success and unpricedSeen[itemID]) then
        return
    end
    unpricedSeen[itemID] = nil
    if ns.Prices.Get(itemID) <= 0 then
        loadedAtZero[itemID] = true -- nothing to recount, now or later
        return
    end
    if not itemInfoPending then
        itemInfoPending = true
        C_Timer.After(ITEM_INFO_DELAY, function()
            itemInfoPending = false
            Invalidate()
        end)
    end
end)

---------------------------------------------------------------------------
-- The character's choices (per character, research R8)
---------------------------------------------------------------------------
local function State()
    return ns.charDB and ns.charDB.bestPlaces or { safe = true, continent = "all" }
end

function BestPlaces.GetSafe()
    return State().safe ~= false
end

-- The one way to change it (CLAUDE.md): fires SETTINGS_CHANGED("bestPlaces") when it changed.
function BestPlaces.SetSafe(on)
    if not ns.charDB or BestPlaces.GetSafe() == (on and true or false) then
        return
    end
    ns.charDB.bestPlaces.safe = on and true or false
    ns.Fire("SETTINGS_CHANGED", "bestPlaces")
end

-- "all", "kalimdor" or "eastern"; a value that is none of them reads as "all".
function BestPlaces.GetContinent()
    local value = State().continent
    return (value == "kalimdor" or value == "eastern") and value or "all"
end

function BestPlaces.SetContinent(value)
    if not ns.charDB or (value ~= "all" and value ~= "kalimdor" and value ~= "eastern")
        or BestPlaces.GetContinent() == value then
        return
    end
    ns.charDB.bestPlaces.continent = value
    ns.Fire("SETTINGS_CHANGED", "bestPlaces")
end

-- A continent value's text: the game's own name of the continent map, by ID (Principle II).
function BestPlaces.ContinentText(value)
    local mapID = ns.GameData.Continents[value]
    return mapID and ns.Catalog.ZoneName(mapID) or ns.L["All"]
end

---------------------------------------------------------------------------
-- The zones' levels (GameData.ZoneLevels), factions (GameData.ZoneFactions) and continents (the map data, cached for
-- the session)
---------------------------------------------------------------------------
local continents = {}

-- The map and its parents, nearest first (Core/Data.lua): the levels', the factions' and the continents' walk.
local MapAndParents = ns.MapAndParents

-- The map's own entry in a GameData table by UiMap ID, else its first listed parent's: a cave, a building or a dungeon
-- map inside a zone takes its zone's. Nil when none is listed.
local function FirstListed(data, mapID)
    for id in MapAndParents(mapID) do
        if data[id] then
            return data[id]
        end
    end
end

-- min, max: the zone's level range from GameData.ZoneLevels (Forever's client has none, V75; the capitals and Moonglade
-- read 1-60), or its first listed parent's; nil when none is listed: such a place is never hidden by its level.
function BestPlaces.ZoneLevels(mapID)
    -- V75, confirmed in game 2026-11-23: the table's ranges show as the game's map does (Riverglades 35-45)
    local range = FirstListed(ns.GameData.ZoneLevels, mapID)
    if range then
        return range[1], range[2]
    end
end

-- "Alliance" or "Horde": the faction whose territory the zone is (GameData.ZoneFactions, or its first listed
-- parent's); nil for a contested zone (every zone not listed).
function BestPlaces.ZoneFaction(mapID)
    return FirstListed(ns.GameData.ZoneFactions, mapID)
end

-- "Alliance" or "Horde": the character's faction (UnitFactionGroup's untranslated tag); nil while the game does not
-- tell it, or for a neutral character: then only the level rule applies.
function BestPlaces.PlayerFaction()
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    return (faction == "Alliance" or faction == "Horde") and faction or nil
end

-- Whether a zone of zoneFaction is hostile to a character of faction: both known and different.
local function IsHostile(zoneFaction, faction)
    return zoneFaction ~= nil and faction ~= nil and zoneFaction ~= faction
end

-- Whether the zone is the other faction's territory for this character.
function BestPlaces.Hostile(zone)
    return IsHostile(zone.faction, BestPlaces.PlayerFaction())
end

-- "Alliance" or "Horde": the faction whose town the area is (GameData.TownFactions, spec 037); nil for any other area.
-- That file came with an update and loads only after a game restart: until then no area is a town.
function BestPlaces.TownFaction(area)
    local towns = ns.GameData.TownFactions
    return area and towns and towns[area] or nil
end

-- The faction of the area's town when that town is hostile to the character, else nil (also with the character's
-- faction not known: nothing is hidden or marked then, spec 037 FR-026).
function BestPlaces.HostileTown(area)
    local town = BestPlaces.TownFaction(area)
    return IsHostile(town, BestPlaces.PlayerFaction()) and town or nil
end

local CONTINENT_TYPE = Enum and Enum.UIMapType and Enum.UIMapType.Continent or 2

-- Whether a map is a continent or above (old records kept a cave's catches on the continent, spec 011): such a map
-- is no place to rank.
function BestPlaces.IsContinent(mapID)
    local info = C_Map.GetMapInfo(mapID)
    return info ~= nil and info.mapType ~= nil and info.mapType <= CONTINENT_TYPE
end

-- The UiMap ID of the zone's continent (its first parent of type Continent), or nil when it cannot be told.
function BestPlaces.Continent(mapID)
    if continents[mapID] == nil then
        -- V76, confirmed in game 2026-11-23: Forever's zones have Kalimdor (1414) or the Eastern Kingdoms (1415) above
        local found = false
        for id, info in MapAndParents(mapID) do
            if info and info.mapType == CONTINENT_TYPE then
                found = id
                break
            end
        end
        continents[mapID] = found
    end
    return continents[mapID] or nil
end

---------------------------------------------------------------------------
-- The numbers of a place (data-model.md "Place numbers")
---------------------------------------------------------------------------
local function ShareOfGold(items, perHour)
    table.sort(items, function(a, b)
        if a.perHour ~= b.perHour then
            return a.perHour > b.perHour
        end
        return a.itemID < b.itemID
    end)
    local top = {}
    for index = 1, math.min(TOP_ITEMS, #items) do
        local item = items[index]
        if item.perHour <= 0 then
            break
        end
        table.insert(top, { itemID = item.itemID, chance = item.chance, price = item.price,
            share = perHour > 0 and item.perHour / perHour or 0 })
    end
    return top
end

-- A view's numbers: the value of one catch over the shown kinds (and, under a camp bonus value, the items it lists),
-- the gold per hour, the unpriced share of the catch's pieces and the items by the gold they bring. Under "Bonus
-- catches only" a tagged item counts with its chance under the bonus (Catalog.ItemNumbers), the gold under a bonus.
local function Numbers(view, bonus)
    local value, pieces, unpriced, items, ranges, reliable = 0, 0, 0, {}, nil, false
    local pace = view.catchesPerHour or 0
    for _, item in ipairs(view.items) do
        if ns.Catalog.IsKindShown(ns.Catalog.ItemKind(item.itemID)) and ns.Catalog.BonusShown(item.bonus, bonus) then
            local chance, littleData, itemPieces = item.chance, view.littleData, item.pieces
            if bonus == "bonusOnly" then
                -- nil without data under its bonus: it earns nothing; its little data is the bonus's. Its pieces
                -- come from the same view as its chance (with the Luremaster switch both hold the talent's extras).
                chance, littleData = ns.Catalog.ItemNumbers(item, view)
                local tag = item.bonus
                if tag and not tag.plain and tag.pieces then
                    itemPieces = tag.pieces
                end
            end
            reliable = reliable or (chance ~= nil and not littleData)
            local perCatch = (chance or 0) * itemPieces
            local price = ns.Prices.Get(item.itemID)
            pieces = pieces + perCatch
            if price <= 0 then
                unpriced = unpriced + perCatch
                unpricedSeen[item.itemID] = not loadedAtZero[item.itemID] or nil
            end
            value = value + perCatch * price
            table.insert(items, { itemID = item.itemID, chance = chance or 0, price = price,
                perHour = perCatch * price * pace })
            if item.ranges then
                ranges = ranges or { min = item.ranges.min, max = item.ranges.max }
                ranges.min = math.min(ranges.min, item.ranges.min)
                ranges.max = math.max(ranges.max, item.ranges.max)
            end
        end
    end
    local perHour = value * pace
    -- Under "Bonus catches only" a place has enough data only when an item's numbers under the bonus do, not on its
    -- total catches: a few bonus casts must not carry it into the top 10.
    local littleData = view.littleData or (bonus == "bonusOnly" and not reliable)
    return { goldPerHour = view.catchesPerHour and perHour or nil, seconds = view.seconds or 0,
        unpriced = pieces > 0 and unpriced / pieces or 0, pieces = pieces, unpricedPieces = unpriced, items = items,
        top = ShareOfGold(items, perHour), catches = view.catches, players = view.players, littleData = littleData,
        ranges = ranges, unreliable = bonus == "bonusOnly" and not reliable }
end

-- Higher gold first, little data last, ties by catches, then order.
local function Before(a, b)
    if a.littleData ~= b.littleData then
        return not a.littleData
    end
    local ga, gb = a.goldPerHour or -1, b.goldPerHour or -1
    if ga ~= gb then
        return ga > gb
    end
    if a.catches ~= b.catches then
        return a.catches > b.catches
    end
    return a.order < b.order
end

---------------------------------------------------------------------------
-- The ranking
---------------------------------------------------------------------------
local rankings = {} -- view filter key + bonus value -> { maps = { mapID -> zone }, ... }
local recent = {} -- the keys of the kept rankings, the latest last: KEEP_RANKINGS of them, as the catalog keeps two
local KEEP_RANKINGS = 2
local BUILD_JOB = "best places"
local queue = {} -- the rankings still to build: the job (ns.Work) walks the first, a dropped one leaves
local spotCache = {} -- mapID|key -> { cells, generation, list }

-- The ranking's place in the queue, nil when it does not wait.
local function QueuePlace(ranking)
    for place, waiting in ipairs(queue) do
        if waiting == ranking then
            return place
        end
    end
end

-- Keeps the latest rankings only; a dropped one takes its spots along.
local function Touch(key)
    for index, kept in ipairs(recent) do
        if kept == key then
            table.remove(recent, index)
            break
        end
    end
    table.insert(recent, key)
    while #recent > KEEP_RANKINGS do
        local dropped = table.remove(recent, 1)
        local place = QueuePlace(rankings[dropped])
        if place then
            table.remove(queue, place)
        end
        rankings[dropped] = nil
        for cacheKey in pairs(spotCache) do
            if cacheKey:sub(-#dropped - 1) == "|" .. dropped then
                spotCache[cacheKey] = nil
            end
        end
    end
end

local function Ranking(filter)
    local viewFilter = ns.Catalog.ViewFilter(filter)
    local key = ns.CatchDB.FilterKey(viewFilter) .. "|" .. tostring(filter.bonus)
    Touch(key)
    local ranking = rankings[key]
    if not ranking then
        -- A copy: the tab changes its own filter table in place, and a build in frame steps must keep querying the
        -- filter it was made for.
        local own = { range = viewFilter.range, source = viewFilter.source, water = viewFilter.water or "all",
            bonus = viewFilter.bonus or "all", talent = viewFilter.talent }
        ranking = { key = key, filter = own, bonus = filter.bonus, maps = {}, state = "empty" }
        rankings[key] = ranking
    end
    return ranking
end

-- Into ranking.maps, or into the table a build by the job fills (swapped in when it ends, so a read meanwhile never
-- ranks old and new numbers together). A zone keeps its top items only: its other ones are read by nobody.
local function Compute(ranking, mapID, into)
    local view = ns.CatchDB.QueryMap(mapID, ranking.filter)
    local zone = Numbers(view, ranking.bonus)
    zone.items = nil
    zone.mapID, zone.order, zone.stamp, zone.generation = mapID, mapID, ns.CatchDB.MapStamp(mapID), generation
    zone.continent, zone.faction = BestPlaces.Continent(mapID), BestPlaces.ZoneFaction(mapID)
    local min, max = BestPlaces.ZoneLevels(mapID)
    zone.levels = min and { min = min, max = max } or nil
    (into or ranking.maps)[mapID] = zone
end

local function Stale(ranking, mapID)
    local zone = ranking.maps[mapID]
    return not zone or zone.stamp ~= ns.CatchDB.MapStamp(mapID) or zone.generation ~= generation
end

-- One chunk of the job: one map of the first ranking in the queue.
local function Step()
    local ranking = queue[1]
    if not ranking then
        return false -- dropped meanwhile (other filters were chosen)
    end
    local mapID = table.remove(ranking.pending)
    if mapID then
        Compute(ranking, mapID, ranking.fresh)
    end
    if not ranking.pending[1] then
        for freshID, zone in pairs(ranking.fresh) do
            ranking.maps[freshID] = zone
        end
        ranking.state, ranking.fresh = "ready", nil
        table.remove(queue, 1)
        Bump()
    end
    return queue[1] ~= nil
end

-- A queue without its job: a map of the first ranking raised an error. It leaves the queue, to be built again at its
-- next request, and the others go on.
local function DropFailed()
    if queue[1] and not ns.Work.IsActive(BUILD_JOB) then
        table.remove(queue, 1).seen = nil
        if queue[1] then
            ns.Work.Run(BUILD_JOB, Step)
        end
    end
end

local function Enqueue(ranking, maps)
    ranking.pending, ranking.fresh = maps, {}
    if ranking.state ~= "ready" then
        ranking.state = "building"
    end
    table.insert(queue, ranking)
    if not ns.Work.IsActive(BUILD_JOB) then
        ns.Work.Run(BUILD_JOB, Step)
    end
end

-- Brings the ranking up to date: the maps whose stamp or generation moved are recomputed, up to SYNC_MAPS at once,
-- more by the job while the last complete ranking answers.
local function Freshen(ranking)
    DropFailed()
    if QueuePlace(ranking) then
        return
    end
    local mark = ns.CatchDB.GetStampVersion() .. ":" .. generation
    if ranking.seen == mark then
        return
    end
    ranking.seen = mark
    local present, changed = {}, {}
    for _, mapID in ipairs(ns.CatchDB.Maps(ranking.filter)) do
        present[mapID] = not BestPlaces.IsContinent(mapID) or nil
    end
    for mapID in pairs(present) do
        if Stale(ranking, mapID) then
            table.insert(changed, mapID)
        end
    end
    local removed = false
    for mapID in pairs(ranking.maps) do
        if not present[mapID] then
            ranking.maps[mapID], removed = nil, true
        end
    end
    if ranking.state ~= "ready" or #changed > SYNC_MAPS then
        Enqueue(ranking, changed)
        return
    end
    for _, mapID in ipairs(changed) do
        Compute(ranking, mapID)
    end
    if #changed > 0 or removed then
        Bump() -- the tab redraws on the version: a new catch must show
    end
end

-- Safe for me hides the other faction's zones (spec 026) and the zones whose lowest level is above the character's
-- plus LEVEL_MARGIN; contested zones only by their level.
local function Passes(zone, safe, continent, level, faction)
    if not zone.goldPerHour or zone.goldPerHour <= 0 or zone.littleData then
        return false
    end
    if safe and IsHostile(zone.faction, faction) then
        return false
    end
    if safe and zone.levels and zone.levels.min > level + LEVEL_MARGIN then
        return false
    end
    return continent == nil or zone.continent == continent
end

-- zones, state: the top zones of the filter ({ mapID, goldPerHour, unpriced, top, catches, players, ranges, levels,
-- continent, faction }), best first; state "building" while no complete ranking exists, else "ready".
function BestPlaces.Zones(filter)
    local ranking = Ranking(filter)
    Freshen(ranking)
    if ranking.state ~= "ready" then
        return {}, "building" -- no complete ranking yet: nothing half-sorted to draw
    end
    local safe, level, faction = BestPlaces.GetSafe(), UnitLevel("player") or 0, BestPlaces.PlayerFaction()
    local continent = ns.GameData.Continents[BestPlaces.GetContinent()]
    local list = {}
    for _, zone in pairs(ranking.maps) do
        if Passes(zone, safe, continent, level, faction) then
            table.insert(list, zone)
        end
    end
    table.sort(list, Before)
    for index = #list, TOP_ZONES + 1, -1 do
        list[index] = nil
    end
    for _, zone in ipairs(list) do
        -- The pools tag (spec 040, research R21), read at each call: the spots change without the zone's stamp.
        zone.pools = (ns.Pools ~= nil and ns.Pools.HasSpots(zone.mapID))
            or next(ns.CatchDB.PoolPlaces(zone.mapID)) ~= nil
    end
    return list, "ready"
end

-- Whether a zone is the other faction's or its lowest level is above the character's (the Level column in red).
function BestPlaces.Unsafe(zone)
    return BestPlaces.Hostile(zone) or (zone.levels ~= nil and zone.levels.min > (UnitLevel("player") or 0))
end

---------------------------------------------------------------------------
-- A zone's subzones and spots
---------------------------------------------------------------------------
-- A group's numbers: gold per hour weighted by each spot's casting time (the summed value over the summed time),
-- the items merged the same way.
local function SumSpots(spots)
    local seconds, catches, players, weighted, byItem, ranges = 0, 0, 0, 0, {}, nil
    local pieces, unpriced = 0, 0 -- the pieces of the group's catch, and those without a price
    for _, spot in ipairs(spots) do
        seconds, catches = seconds + spot.seconds, catches + spot.catches
        players = math.max(players, spot.players)
        weighted = weighted + (spot.goldPerHour or 0) * spot.seconds
        pieces = pieces + spot.pieces * spot.catches
        unpriced = unpriced + spot.unpricedPieces * spot.catches
        for _, item in ipairs(spot.items) do
            local entry = byItem[item.itemID] or { itemID = item.itemID, price = item.price, perHour = 0, chance = 0 }
            entry.perHour = entry.perHour + item.perHour * spot.seconds
            entry.chance = entry.chance + item.chance * spot.catches
            byItem[item.itemID] = entry
        end
        if spot.ranges then
            ranges = ranges or { min = spot.ranges.min, max = spot.ranges.max }
            ranges.min, ranges.max = math.min(ranges.min, spot.ranges.min), math.max(ranges.max, spot.ranges.max)
        end
    end
    local items = {}
    for _, entry in pairs(byItem) do
        entry.perHour = seconds > 0 and entry.perHour / seconds or 0
        entry.chance = catches > 0 and entry.chance / catches or 0
        table.insert(items, entry)
    end
    local perHour = seconds > 0 and weighted / seconds or nil
    local unreliable = true -- under "Bonus catches only": none of its spots has numbers under the bonus to trust
    for _, spot in ipairs(spots) do
        unreliable = unreliable and spot.unreliable == true
    end
    return { goldPerHour = perHour, seconds = seconds, catches = catches, players = players, ranges = ranges,
        unpriced = pieces > 0 and unpriced / pieces or 0, items = items, top = ShareOfGold(items, perHour or 0),
        littleData = catches < ns.CatchDB.LITTLE_DATA or unreliable, unreliable = unreliable }
end

-- The zone's elements for the list: subzone groups and spot rows (Catalog.GroupSpots), best first; and a note key.
-- The town rule of Safe for me (spec 037 research R13), beside the zone rule of spec 026: a spot in a town of the other
-- faction carries `town` (that faction), and so does its subzone's group; with Safe for me on such spots are left out
-- before grouping, so a group's numbers and pin follow the shown spots. When every spot was left out, the list is
-- empty and the note is "hostileTowns". The zone's own numbers (Zones) are not touched.
function BestPlaces.Spots(mapID, filter)
    local ranking = Ranking(filter)
    local cells = ns.CatchDB.QueryCells(mapID, ranking.filter)
    local safe, faction = BestPlaces.GetSafe(), BestPlaces.PlayerFaction()
    local cacheKey = mapID .. "|" .. (safe and "safe" or "all") .. ":" .. (faction or "-") .. "|" .. ranking.key
    local cached = spotCache[cacheKey]
    if cached and cached.cells == cells and cached.generation == generation then
        return cached.list, cached.note
    end
    local rows, dropped = {}, 0
    local pooled = ns.CatchDB.PoolPlaces(mapID) -- the pools tag (spec 040): cells with pool catches
    for _, view in ipairs(cells) do
        local row = Numbers(view, ranking.bonus)
        row.cell, row.point, row.area, row.order = view.cell, view.point, view.area, view.cell
        row.pools = pooled[view.cell] == true
        row.town = BestPlaces.HostileTown(row.area)
        if safe and row.town then
            dropped = dropped + 1
        else
            row.name = ns.Catalog.SpotName(row)
            row.pin = row.point and ns.MapPin.Target({ mapID }, row.point.x, row.point.y)
            table.insert(rows, row)
        end
    end
    table.sort(rows, Before)
    local list = ns.Catalog.GroupSpots(rows, SumSpots, Before)
    for _, element in ipairs(list) do
        if element.spots then
            -- A subzone lies in one town; "No subzone" (areas the client cannot name) may mix: marked only when every
            -- spot is.
            local town = element.spots[1].town
            for _, spot in ipairs(element.spots) do
                if spot.town ~= town then
                    town = nil
                end
            end
            element.town = town
            for _, spot in ipairs(element.spots) do
                element.pools = element.pools or spot.pools
            end
        end
    end
    local note = (#rows == 0 and dropped > 0) and "hostileTowns" or nil
    spotCache[cacheKey] = { cells = cells, generation = generation, list = list, note = note }
    return list, note
end

-- "12g 30s": the gold per hour as the game writes money.
function BestPlaces.FormatGold(copper)
    return ns.FormatMoney(math.floor((copper or 0) + 0.5))
end

-- Lines for /okf debug: counts and states only, never a place's or an item's name.
function BestPlaces.Describe()
    local lines = {}
    for key, ranking in pairs(rankings) do
        table.insert(lines, ("best places %s: %s, %d maps"):format(key, ranking.state, ns.CountKeys(ranking.maps)))
    end
    table.sort(lines)
    table.insert(lines, ("safe %s, continent %s, faction %s"):format(tostring(BestPlaces.GetSafe()),
        BestPlaces.GetContinent(), BestPlaces.PlayerFaction() or "none"))
    return lines
end
