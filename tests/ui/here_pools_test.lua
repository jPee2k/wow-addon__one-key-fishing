-- UI/CatchHere.lua (spec 040, research R21): "What can be caught here" shows, on a map with fishing pool spots, the
-- kinds' icons, "Fishing pools: N spots" and a pin to the spot nearest the player; nothing on a map without spots.

player_map_id = 1446
player_map_position = { 0.5, 0.5 }
fishing_rank = 230
waypoint_maps[1446] = true
map_world_sizes[1446] = { 1000, 1000 } -- spots need the map's size
map_names[1446] = "Tanaris"
item_icons[6358], item_icons[13422] = 1001, 1002
load_addon()

local L = ns.L
local OILY, TRUNK = 2 ^ 17, 2 ^ 16 -- 180750 (sign 6358), 180712 (sign 13422)
ns.GameData.PoolSpots[1446] = { 600, 500, OILY, 520, 520, TRUNK, 530, 540, OILY }
ns.Pools.private.Changed()

ns.StatsFrame.Toggle()
local window = _G.OneKeyFishingStatsFrame
click(L["What can be caught here"], window)
local here = stats_page("herePage")

test("a map with spots: the count, one icon per kind, the pin", function()
    tick(window, 1)
    eq(here.pools:IsShown(), true)
    eq(here.pools.text.text, L["Fishing pools: %d spots"]:format(3))
    local icons = {}
    for _, icon in ipairs(here.pools.icons) do
        if icon:IsShown() then
            table.insert(icons, icon.texture)
        end
    end
    same(icons, { 1001, 1002 }, "the signs, each once")
end)

test("the pin goes to the spot nearest the player", function()
    here.pools.pin.scripts.OnClick(here.pools.pin)
    assert(user_waypoint, "a pin was set")
    near(user_waypoint.position.x, 0.52)
    near(user_waypoint.position.y, 0.52)
end)

test("the pin reads the player's position at the click, not where the line was drawn", function()
    user_waypoint = nil
    player_map_position = { 0.59, 0.5 } -- the same cell: the line is not drawn again
    here.pools.pin.scripts.OnClick(here.pools.pin)
    near(user_waypoint.position.x, 0.6)
    near(user_waypoint.position.y, 0.5)
    player_map_position = { 0.5, 0.5 }
end)

test("a map without spots hides the line", function()
    player_map_id = 1434
    fire("ZONE_CHANGED_NEW_AREA")
    tick(window, 1)
    eq(here.pools:IsShown(), false)
end)
