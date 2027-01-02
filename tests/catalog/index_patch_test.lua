-- Catalog.lua (specs/044-performance, research R8): after a catch only the changed map's places are made anew, and a
-- tooltip waits for nothing: it reads the index as it is and leaves the renewal to the job "catalog". The tests share
-- one login, in order.

local FISH, TROUT, PIKE, GEM = 6291, 6303, 6304, 6355
for itemID, name in pairs({ [FISH] = "Fish", [TROUT] = "Trout", [PIKE] = "Pike", [GEM] = "Gem" }) do
    item_names[itemID] = name
end

player_map_id, player_map_position, fishing_rank = 1415, { 0.43, 0.78 }, 230
load_addon(function()
    local cells = {}
    for n = 0, 7 do
        cells[(1415 + n) .. ":3:47"] = catch_cell(60 + n, 0, { [FISH] = { 20 + n, 20 }, [TROUT] = { 9, 9 },
            [PIKE] = n > 4 and { 5, 5 } or nil })
    end
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = cells }
end)
fish_cast({ { FISH, 1 }, { TROUT, 1 }, { PIKE, 1 }, { GEM, 1 } }) -- later catches of these move one map only

local Catalog, CatchDB = ns.Catalog, ns.CatchDB
local ALL = Catalog.DefaultFilter()
Catalog.Items(ALL)
advance(0)

-- Counts CatchDB.QueryMap's calls while fn runs.
local function Queries(fn)
    local queryMap, count = CatchDB.QueryMap, 0
    with({ { CatchDB, "QueryMap", function(...)
        count = count + 1
        return queryMap(...)
    end } }, fn)
    return count
end

-- The tooltip's lines as one text.
local function Lines(itemID)
    local out = {}
    for _, line in ipairs(Catalog.TooltipLines(itemID) or {}) do
        table.insert(out, line.zone .. " " .. line.right)
    end
    return table.concat(out, "; ")
end

local function Catch(mapID, items)
    player_map_id = mapID
    map_names[mapID] = "Zone " .. mapID
    fish_cast(items)
end

-- Everything the index answers, as one text.
local function Whole()
    local out = {}
    for _, row in ipairs(Catalog.Items(ALL)) do
        table.insert(out, ("%s:%d:%.4f"):format(row.name, row.zones, row.chance))
        for _, place in ipairs(Catalog.Places(row.itemID, ALL)) do
            table.insert(out, ("%d/%d/%d/%.4f"):format(place.mapID, place.catches, place.itemCatches, place.chance))
        end
    end
    return table.concat(out, " ")
end

-- The place lists of the index sorted while fn runs.
local function Sorted(fn)
    local sort, lists = table.sort, {}
    with({ { table, "sort", function(list, before)
        if type(list[1]) == "table" and list[1].order and list[1].view then
            table.insert(lists, list)
        end
        return sort(list, before)
    end } }, fn)
    return lists
end

test("a catch renews one map: the other maps' places stay, only the lists that hold the map are sorted", function()
    local held = {}
    for _, list in ipairs(Sorted(function()
        ns.Fire("SHARED_DATA_CHANGED")
        Catalog.Items(ALL)
        advance(0)
    end)) do
        for _, place in ipairs(list) do
            held[place.item.itemID .. ":" .. place.mapID] = place
        end
    end
    eq(ns.CountKeys(held), 8 + 8 + 4 + 1, "every place, seen in a whole build")
    local version = Catalog.GetVersion()
    Catch(1416, { { FISH, 1 } })
    local lists
    eq(Queries(function() lists = Sorted(function() Catalog.Items(ALL) end) end), 1, "one map's view")
    assert(Catalog.GetVersion() > version, "the tab redraws")
    eq(#lists, 2, "the lists of the fish and the trout of map 1416, not the pike's")
    local kept, new = 0, 0
    for _, list in ipairs(lists) do
        for _, place in ipairs(list) do
            if place == held[place.item.itemID .. ":" .. place.mapID] then
                kept = kept + 1
                assert(place.mapID ~= 1416, "not the changed map's")
            else
                new = new + 1
                eq(place.mapID, 1416)
            end
        end
    end
    eq(kept, 14)
    eq(new, 2)
end)

test("patched lists equal a whole build's: a new item, a new map, a map that went", function()
    Catch(1417, { { PIKE, 1 }, { GEM, 1 } }) -- items the map had no place of
    Whole()
    Catch(3001, { { FISH, 1 } }) -- a new map
    Whole()
    local cells = {}
    for key, cell in pairs(ns.SeedData.cells) do
        cells[key] = not key:find("^1420") and cell or nil
    end
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = cells }
    ns.Fire("SHARED_DATA_CHANGED")
    Catalog.Items(ALL)
    advance(0)
    local patched = Whole()
    assert(not patched:find(" 1420/", 1, true), "the map went")
    assert(patched:find(" 3001/", 1, true), "the new one is there")
    local fresh = {}
    for _, mapID in ipairs(CatchDB.Maps(ALL)) do
        for _, item in ipairs(CatchDB.QueryMap(mapID, ALL).items) do
            fresh[item.itemID] = (fresh[item.itemID] or 0) + 1
        end
    end
    for _, row in ipairs(Catalog.Items(ALL)) do
        eq(row.zones, fresh[row.itemID], row.name)
    end
end)

test("a tooltip after a catch computes nothing; the job brings its lines a frame later", function()
    local before = Lines(TROUT)
    Catch(1415, { { TROUT, 1 } })
    local lines, timersBefore = nil, #timers
    eq(Queries(function() lines = Lines(TROUT) end), 0, "no view inside the tooltip")
    eq(lines, before, "the lines from before the catch")
    eq(ns.Work.IsActive("catalog"), true)
    eq(#timers - timersBefore, 1, "the driver's timer only")
    local runs = ns.Work.Numbers("catalog").runs
    Lines(TROUT)
    eq(ns.Work.Numbers("catalog").runs, runs, "a second tooltip starts nothing")
    eq(Queries(run_frame), 1, "one map, one chunk")
    eq(ns.Work.IsActive("catalog"), false)
    assert(Lines(TROUT) ~= before, "the fresh lines")
    eq(ns.Work.IsActive("catalog"), false, "nothing moved since")
end)

test("four changed maps are four chunks", function()
    for mapID = 1415, 1418 do
        Catch(mapID, { { TROUT, 1 } })
    end
    Catalog.TooltipLines(TROUT)
    local chunks = ns.Work.Numbers("catalog").chunks
    for _ = 1, 4 do
        eq(Queries(run_frame), 1)
    end
    eq(ns.Work.Numbers("catalog").chunks - chunks, 4)
    eq(ns.Work.IsActive("catalog"), false)
end)

test("a window's read finishes a tooltip's refresh and is complete at once", function()
    Catch(1415, { { TROUT, 1 } })
    Catch(1416, { { TROUT, 1 } })
    Catalog.TooltipLines(TROUT)
    Catch(1417, { { TROUT, 1 } }) -- after the refresh started
    local whole = Whole()
    eq(ns.Work.IsActive("catalog"), false)
    ns.Fire("SHARED_DATA_CHANGED")
    Catalog.Items(ALL)
    advance(0)
    eq(Whole(), whole, "nothing was missing")
end)
