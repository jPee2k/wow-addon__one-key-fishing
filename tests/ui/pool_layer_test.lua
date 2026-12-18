-- UI/PoolMapLayer.lua (spec 040, research R20): one icon per spot of the shown map (its first kind's signature item),
-- bright when confirmed, faint and desaturated when only bundled; settings.poolMap hides both layers; the minimap
-- places the spots around the player within the view; the world map's tooltip names the kinds and the state.

player_map_id = 1446
player_map_position = { 0.5, 0.5 }
map_world_sizes[1446] = { 1000, 1000 }
minimap_radius = 100
world_map_id = 1446
load_addon()
Minimap:SetSize(200, 200)

local Pools, P = ns.Pools, ns.Pools.private
local OILY, TRUNK = 2 ^ 17, 2 ^ 16 -- 180750 (sign 6358), 180712 (sign 13422)
item_icons[6358], item_icons[13422] = 1001, 1002
ns.GameData.PoolSpots[1446] = { 500, 450, OILY, 800, 500, TRUNK } -- 50 yards north; 300 yards east
P.Changed()

local layer = ns.PoolLayer
local pin
for _, acquired in ipairs(world_map_acquired) do
    if acquired.pinTemplate == "OneKeyFishingPoolPinTemplate" then
        pin = acquired
    end
end

local function shown(owner)
    local list = {}
    for _, texture in ipairs(owner.icons or {}) do
        if texture:IsShown() then
            table.insert(list, texture)
        end
    end
    return list
end

test("one icon per spot of the shown map: the sign's icon, faint when only bundled", function()
    assert(pin, "the pin")
    WorldMapFrame:ResizeCanvas(1000, 1000)
    local list = shown(pin)
    eq(#list, 2)
    eq(list[1].texture, 1001, "Oily Blackmouth")
    eq(list[2].texture, 1002, "Stonescale Eel")
    near(list[1].alpha, 0.45)
    eq(list[1].desaturated, true)
    Pools.SetShared({}, { [1446] = { 500, 450, OILY } })
    list = shown(pin)
    eq(list[1].alpha, 1, "confirmed")
    eq(list[1].desaturated, false)
    Pools.SetShared()
end)

test("another map without spots shows none", function()
    WorldMapFrame:ChangeMap(1434)
    eq(#shown(pin), 0)
    WorldMapFrame:ChangeMap(1446)
    eq(#shown(pin), 2)
end)

test("the minimap: the spots within the view, around the player", function()
    layer.Refresh()
    local list = shown(layer.overlay)
    eq(#list, 1, "the spot 300 yards away is outside the view")
    local point = anchor(list[1], "CENTER")
    near(point[4], 0)
    near(point[5], 50, "50 yards north is 50 pixels up")
end)

test("the switch off hides both layers", function()
    ns.db.settings.poolMap = false
    ns.Fire("SETTINGS_CHANGED", "poolMap")
    eq(#shown(pin), 0, "world map")
    eq(layer.overlay:IsShown(), false, "minimap")
    ns.db.settings.poolMap = true
    ns.Fire("SETTINGS_CHANGED", "poolMap")
    eq(#shown(pin), 2)
end)

test("the world map's tooltip names the kinds and the state of the spot under the cursor", function()
    local cursor = { 0.503, 0.452 }
    WorldMapFrame.ScrollContainer = { GetNormalizedCursorPosition = function() return cursor[1], cursor[2] end }
    tick(pin, 0.2)
    local text = table.concat(tooltip_lines, "\n")
    assert(text:find("Item 6358", 1, true), "the kind by its signature item (the stub's link):\n" .. text)
    assert(text:find(ns.L["Possible spot"], 1, true), "the state:\n" .. text)
    cursor = { 0.2, 0.2 }
    tick(pin, 0.2)
    eq(tooltip_shown, false, "hidden away from a spot")
    WorldMapFrame.ScrollContainer = nil
end)

test("no tooltip while the cursor is off the visible map, and again over the same spot after the map closed", function()
    local over = false
    WorldMapFrame.ScrollContainer = { GetNormalizedCursorPosition = function() return 0.503, 0.452 end,
        IsMouseOver = function() return over end }
    tooltip_shown = false
    tick(pin, 0.2)
    eq(tooltip_shown, false, "the canvas past the view")
    over = true
    tick(pin, 0.2)
    eq(tooltip_shown, true, "over the map")
    pin:Hide() -- the map closes (M or Escape)
    eq(tooltip_shown, false, "the tooltip closes with it, never left following the cursor")
    pin:Show()
    tick(pin, 0.2)
    eq(tooltip_shown, true, "the same spot after the map opened again")
    WorldMapFrame.ScrollContainer = nil
end)

test("the minimap follows the player's map out of a cave without a new zone (ZONE_CHANGED)", function()
    player_map_id = 1414 -- a cave reports the continent: no spots
    layer.Refresh()
    eq(layer.overlay:IsShown(), false)
    player_map_id = 1446 -- out of the cave, the same zone: no ZONE_CHANGED_NEW_AREA
    fire("ZONE_CHANGED")
    eq(layer.overlay:IsShown(), true)
    player_map_id = 1414
    fire("ZONE_CHANGED_INDOORS")
    eq(layer.overlay:IsShown(), false, "indoors")
    player_map_id = 1446
    layer.Refresh()
end)
