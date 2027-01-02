-- UI/Widgets.lua, UI/PoolMapLayer.lua and UI/ContestMapLayer.lua (specs/044-performance, research R7): the minimap's
-- icons are placed again only when the player, the minimap or the list of the icons changed.

fishing_rank = 150
player_map_id = 1434
player_map_position = { 0.31, 0.75 }
player_position = { 100, 200 }
map_world_sizes[1434] = { 1000, 1000 }
minimap_radius = 100
set_realm_clock(realm_epoch(2026, 12, 13, 14, 30))
load_addon(function()
    ns.SeedData.contest = { map = 1434, grid = 50, squares = {
        [37 * 50 + 15] = { t = 80, p = 3 }, [37 * 50 + 16] = { t = 30, p = 1 }, [2] = { t = 50, p = 2 } } }
end)
Minimap:SetSize(200, 200)
local settings = ns.db.settings
settings.contestHelper, settings.contestAreas, settings.contestAreasWhen = true, true, "always"
settings.poolMap = true
local KIND = 2 ^ 17
local flat = { 310, 740, KIND, 320, 760, KIND, 800, 100, KIND }
ns.GameData.PoolSpots[1434] = flat
local Changed = ns.Pools.private.Changed
Changed()
ns.ContestLayer.Refresh()

local pools, contest = ns.PoolLayer.overlay, nil
for _, frame in ipairs(frames) do
    if frame.areas and frame.mask then
        contest = frame
    end
end
assert(contest, "the contest's overlay")

local touches = 0
for _, list in ipairs({ pools.icons, contest.areas }) do
    for _, name in ipairs({ "SetPoint", "Show", "Hide" }) do
        for _, texture in ipairs(list) do
            local call = texture[name]
            texture[name] = function(...)
                touches = touches + 1
                return call(...)
            end
        end
    end
end

-- The touches of the icons by `count` ticks of both overlays.
local function Ticks(count)
    touches = 0
    for _ = 1, count or 1 do
        tick(pools, 0.06)
        tick(contest, 0.06)
    end
    return touches
end

local function Shown(list)
    local shown = {}
    for _, texture in ipairs(list) do
        if texture:IsShown() then
            table.insert(shown, texture)
        end
    end
    return shown
end

test("a player who stands still: 20 ticks touch nothing", function()
    Ticks()
    eq(#Shown(pools.icons), 2)
    eq(#Shown(contest.areas), 2)
    eq(Ticks(20), 0)
end)

test("a step, a zoom and another width of the minimap place the icons again", function()
    player_position, player_map_position = { 101, 200 }, { 0.311, 0.75 }
    assert(Ticks() > 0, "a step")
    near(anchor(pools.icons[1], "CENTER")[4], -1)
    eq(Ticks(), 0)
    minimap_radius = 50
    assert(Ticks() > 0, "a zoom")
    near(anchor(pools.icons[1], "CENTER")[5], 20)
    eq(Ticks(), 0)
    Minimap:SetSize(100, 100)
    assert(Ticks() > 0, "the width")
    near(anchor(pools.icons[1], "CENTER")[5], 10)
    minimap_radius = 100
    Minimap:SetSize(200, 200)
    Ticks()
end)

test("a turn counts only while the minimap rotates", function()
    player_facing = 1
    eq(Ticks(), 0, "rotateMinimap off")
    C_CVar.SetCVar("rotateMinimap", "1")
    fire("CVAR_UPDATE", "rotateMinimap", "1")
    Ticks()
    player_facing = math.pi / 2
    assert(Ticks() > 0, "a turn")
    near(math.abs(anchor(pools.icons[1], "CENTER")[4]), 10)
    eq(Ticks(), 0)
    C_CVar.SetCVar("rotateMinimap", "0")
    fire("CVAR_UPDATE", "rotateMinimap", "0")
    Ticks()
    near(anchor(pools.icons[1], "CENTER")[5], 10)
    eq(Ticks(), 0)
end)

test("a new list places every icon at once for a player who does not move", function()
    flat[1], flat[2] = 300, 750 -- another spot under the first texture
    Changed()
    local first = anchor(pools.icons[1], "CENTER")
    near(first[4], -11)
    near(first[5], 0)
    eq(#Shown(pools.icons), 2)
    eq(Ticks(), 0)
    for _ = 1, 2 do
        settings.poolMap = false
        ns.Fire("SETTINGS_CHANGED", "poolMap")
        eq(pools:IsShown(), false)
        settings.poolMap = true
        ns.Fire("SETTINGS_CHANGED", "poolMap")
        eq(#Shown(pools.icons), 2)
    end
    settings.contestAreas = false
    ns.Fire("SETTINGS_CHANGED", "contestAreas")
    eq(#Shown(contest.areas), 0)
    settings.contestAreas = true
    ns.Fire("SETTINGS_CHANGED", "contestAreas")
    eq(#Shown(contest.areas), 2)
    ns.Fire("CONTEST_CHANGED", "map")
    eq(#Shown(contest.areas), 2)
end)

test("without a view the icons hide, and the next tick with one places them", function()
    local at = player_map_position
    player_map_position, player_position = nil, { 300, 300 }
    Ticks()
    eq(#Shown(pools.icons) + #Shown(contest.areas), 0)
    player_map_position = at
    Ticks()
    eq(#Shown(pools.icons), 2)
    eq(#Shown(contest.areas), 2)
end)

test("without a position of the game's (an instance) every tick looks", function()
    player_position = nil
    Ticks()
    local views, view = 0, ns.MinimapView
    ns.MinimapView = function(...)
        views = views + 1
        return view(...)
    end
    Ticks(5)
    ns.MinimapView = view
    eq(views, 10)
    eq(Ticks(5), 0, "an icon that stays is not touched")
end)

test("ns.MinimapView gives one table", function()
    assert(ns.MinimapView(1434) == ns.MinimapView(1434))
end)
