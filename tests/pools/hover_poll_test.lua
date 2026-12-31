-- Pools/Hover.lua (specs/044-performance, research R10): the poll over the same object looks its name up once and
-- renews the hover's table; the player's place is asked once a read.

player_map_id = 1446
player_map_position = { 0.5, 0.5 }
map_world_sizes[1446] = { 1000, 1000 }
load_addon()

local Pools, P = ns.Pools, ns.Pools.private
local OILY = ns.GameData.PoolNames[180750].enUS
ns.db.settings.poolNotices = false

GetMouseFoci = function() return {} end
local text
C_TooltipInfo.GetWorldCursor = function()
    return text and { type = Enum.TooltipDataType.Object, lines = { { leftText = text } } }
end
ns.Fire("MODE_CHANGED", true)
ns.Mode.IsActive = function() return true end

local lookups, lookup = 0, P.LookupName
P.LookupName = function(...)
    lookups = lookups + 1
    return lookup(...)
end
local places, place = 0, P.PlayerPlace
P.PlayerPlace = function()
    places = places + 1
    return place()
end

local function Read()
    lookups, places = 0, 0
    P.Read()
end

test("a second read of the same text looks nothing up and renews the same table", function()
    text = OILY
    Read()
    eq(lookups, 1)
    eq(places, 1)
    local hover = P.Hover()
    local ids, time = hover.ids, hover.time
    advance(1)
    Read()
    eq(lookups, 0)
    eq(places, 1, "the check of the old hover included")
    assert(P.Hover() == hover, "the same table")
    assert(hover.ids == ids, "its kinds")
    eq(hover.time, time + 1)
end)

test("a changed knowledge, another text and another map look it up again", function()
    P.Changed()
    Read()
    eq(lookups, 1)
    text = "Rickety Crate"
    Read()
    eq(lookups, 1)
    Read()
    eq(lookups, 0, "no pool's name either")
    text = OILY
    Read()
    eq(lookups, 1)
    local zone, elsewhere = {}, 0
    for id, kind in pairs(ns.GameData.Pools.KINDS) do
        for _, mapID in ipairs(kind.zones or {}) do
            zone[mapID] = zone[mapID] or {}
            zone[mapID][id] = true
        end
    end
    for mapID in pairs(zone) do
        player_map_id = mapID
        Read()
        same(P.Hover().ids, P.NarrowToZone(lookup(OILY), mapID))
        elsewhere = elsewhere + lookups
    end
    assert(elsewhere >= ns.CountKeys(zone) - 1, "each map asked")
    player_map_id = 1446
end)

test("the kinds a judgment kept are not written by a later read", function()
    text = OILY
    Read()
    local ids = P.Hover().ids
    local before = table.concat(ids, ",")
    text = ns.GameData.PoolNames[180712].enUS
    Read()
    eq(table.concat(ids, ","), before)
    assert(P.Hover().ids ~= ids)
end)
