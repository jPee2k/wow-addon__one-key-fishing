-- FR-023 of specs/044-performance: the item data the client loads for others (the bags, the auction house) leads to no
-- refresh, redraw or version bump while the addon's windows are closed and nothing is awaited; an awaited item does.

local CAUGHT, OTHER = 6291, 4306
player_map_id, player_map_position, fishing_rank = 1415, { 0.43, 0.78 }, 230
OneKeyFishingDB = { shareNotice = true, shareNoticeChannel = true, settings = { tooltipChances = false } }
load_addon()
fish_cast({ { CAUGHT, 1 } })
advance(30)

local function Data(itemID)
    fire("GET_ITEM_INFO_RECEIVED", itemID, true)
    fire("ITEM_DATA_LOAD_RESULT", itemID, true)
    fire("QUEST_DATA_LOAD_RESULT", itemID, true)
    fire("SPELL_DATA_LOAD_RESULT", itemID, true)
end

-- The calls fn makes of the functions the handlers would work with.
local WATCHED = { { "Catalog", { "Refresh", "Items", "Places" } }, { "BestPlaces", { "Zones", "Spots" } },
    { "Gear", { "GetItems", "Candidates", "FindBestPole", "Conflicts" } }, { "Prices", { "Get" } },
    { "Stats", { "GetTotal" } }, { "Skill", { "Get" } }, { "CatchDB", { "Query", "QueryMap", "Maps" } } }

local function Calls(fn)
    local calls, swaps = 0, {}
    for _, watched in ipairs(WATCHED) do
        local module = ns[watched[1]]
        for _, name in ipairs(watched[2]) do
            local call = module[name]
            if call then
                table.insert(swaps, { module, name, function(...)
                    calls = calls + 1
                    return call(...)
                end })
            end
        end
    end
    with(swaps, fn)
    return calls
end

test("with every window closed the data of an item nobody asked for does nothing", function()
    local version, armed = ns.Catalog.GetVersion(), #timers
    eq(Calls(function() Data(OTHER) end), 0)
    eq(ns.Catalog.GetVersion(), version)
    eq(#timers, armed)
end)

test("the statistics window shown redraws for a caught item only", function()
    ns.db.settings.compactWithMode = false
    ns.StatsFrame.Toggle()
    ns.StatsFrame.Tick()
    local refreshes, refresh = 0, ns.StatsFrame.Refresh
    ns.StatsFrame.Refresh = function(...)
        refreshes = refreshes + 1
        return refresh(...)
    end
    Data(OTHER)
    ns.StatsFrame.Tick()
    eq(refreshes, 0)
    Data(CAUGHT)
    ns.StatsFrame.Tick()
    eq(refreshes, 1)
end)
