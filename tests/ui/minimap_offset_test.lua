-- UI/Widgets.lua: ns.MinimapView and ns.MinimapOffset (spec 040, research R20), the minimap math the contest layer
-- and the pools layer share: yards from the player, turned with the minimap, pixels per yard, nil beyond the view.

player_map_id = 1446
player_map_position = { 0.5, 0.5 }
map_world_sizes[1446] = { 1000, 1000 }
minimap_radius = 100
load_addon()
Minimap:SetSize(200, 200)

test("unrotated: the yards from the player and pixels per yard", function()
    local view = assert(ns.MinimapView(1446))
    local dx, dy, scale = ns.MinimapOffset(view, 0.53, 0.46)
    near(dx, 30)
    near(dy, -40)
    near(scale, 100 / 100)
end)

test("rotated: turned by the facing, as the contest layer turned it", function()
    C_CVar.SetCVar("rotateMinimap", "1")
    fire("CVAR_UPDATE", "rotateMinimap", "1")
    player_facing = math.pi / 2
    local view = assert(ns.MinimapView(1446))
    local dx, dy = ns.MinimapOffset(view, 0.53, 0.5)
    -- dx * cos - dy * sin, dx * sin + dy * cos with dx 30, dy 0 and a quarter turn
    near(dx, 0)
    near(dy, 30)
    C_CVar.SetCVar("rotateMinimap", "0")
    fire("CVAR_UPDATE", "rotateMinimap", "0")
    player_facing = nil
end)

test("beyond the view radius nil, within the margin a value", function()
    local view = assert(ns.MinimapView(1446))
    eq(ns.MinimapOffset(view, 0.61, 0.5), nil, "110 yards")
    assert(ns.MinimapOffset(view, 0.61, 0.5, 15), "110 yards, a 15-yard margin")
    assert(ns.MinimapOffset(view, 0.59, 0.5), "90 yards")
end)

test("no view without the position, the map's size or the radius", function()
    player_map_position = nil
    eq(ns.MinimapView(1446), nil, "no position")
    player_map_position = { 0.5, 0.5 }
    eq(ns.MinimapView(9002), nil, "no size")
    minimap_radius = 0
    eq(ns.MinimapView(1446), nil, "no radius")
    minimap_radius = 100
end)
