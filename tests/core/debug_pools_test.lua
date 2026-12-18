-- Debug.lua, /okf debug: the "Fishing pools" section (spec 040, research R22).

player_map_id = 1446
map_world_sizes[1446] = { 1000, 1000 }
player_map_position = { 0.5, 0.5 }
player_facing = 1
fishing_rank = 300
load_addon()

local P = ns.Pools.private

local function made()
    local _, report = ns.Debug.Report()
    return assert(report, "the report was made")
end

test("the section shows the hover, the sticky pool, the judgments, the names and the map's spots", function()
    ns.GameData.PoolSpots[1446] = { 500, 485, 2 ^ 16 }
    P.Changed()
    local text = made()
    assert(text:find("-- Fishing pools --", 1, true), "the section:\n" .. text)
    assert(text:find("hover: none", 1, true), "no hover:\n" .. text)
    assert(text:find("sticky: none", 1, true), "no sticky pool:\n" .. text)
    assert(text:find("names (enUS): bundled 14", 1, true), "the names (14 distinct in enUS):\n" .. text)
    assert(text:find("map 1446: 1 spots (confirmed 0, faint 1; bundled 1, shared 0, own 0), own points 0", 1, true),
        "the spots:\n" .. text)
    enter_fishing_mode()
    world_cursor = { type = 4, lines = { { leftText = "Stonescale Eel Swarm" } } }
    P.Read()
    world_cursor = nil
    fish_cast({ { 13422, 1 } })
    text = made()
    assert(text:find("hover: 180712, 12 s ago", 1, true), "the hover:\n" .. text)
    assert(text:find("sticky: 180712, 1 catches", 1, true), "the sticky pool:\n" .. text)
    assert(text:find("cast " .. ns.GetFishingCastID() .. ": hover 180712", 1, true), "the judgment:\n" .. text)
    assert(not text:find("!! failed", 1, true), "no section failed:\n" .. text)
end)
