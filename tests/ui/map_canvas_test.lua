-- UI/PoolMapLayer.lua and UI/ContestMapLayer.lua (specs/044-performance, research R7): a closed map is not drawn; the
-- client refreshes its providers when it is shown, and the layers draw then, from the data of that moment.

fishing_rank = 150
player_map_id = 1434
player_map_position = { 0.3, 0.75 }
map_world_sizes[1434] = { 6380, 4250 }
world_map_id = 1434
set_realm_clock(realm_epoch(2026, 12, 13, 14, 30))
load_addon(function()
    ns.SeedData.contest = { map = 1434, grid = 50, squares = { [37 * 50 + 15] = { t = 80, p = 3 } } }
end)
local settings = ns.db.settings
settings.contestHelper, settings.contestAreas, settings.contestAreasWhen = true, true, "always"
settings.poolMap = true
local KIND = 2 ^ 17 -- 180750, sign 6358
local flat = { 500, 450, KIND }
ns.GameData.PoolSpots[1434] = flat

local pins = {}
for _, acquired in ipairs(world_map_acquired) do
    pins[acquired.pinTemplate] = acquired
end
local pool, contest = pins.OneKeyFishingPoolPinTemplate, pins.OneKeyFishingContestPinTemplate

local function Shown(list)
    local count = 0
    for _, texture in ipairs(list or {}) do
        count = count + (texture:IsShown() and 1 or 0)
    end
    return count
end

-- The number of times fn draws a canvas: both pins are placed at every draw.
local function Draws(fn)
    local count = 0
    local place = WorldMapFrame.SetPinPosition
    WorldMapFrame.SetPinPosition = function(...)
        count = count + 1
        return place(...)
    end
    fn()
    WorldMapFrame.SetPinPosition = place
    return count
end

local function RefreshBoth()
    ns.PoolLayer.Refresh()
    ns.ContestLayer.Refresh()
end

test("with the map closed nothing is drawn; opened, it draws the data as it is then", function()
    ns.Pools.private.Changed()
    WorldMapFrame:Hide()
    eq(Draws(RefreshBoth), 0)
    flat[4], flat[5], flat[6] = 700, 700, KIND
    eq(Draws(function() ns.Pools.private.Changed() end), 0)
    eq(Draws(function() WorldMapFrame:Show() end), 2, "each layer once")
    eq(Shown(pool.icons), 2)
    eq(Shown(contest.areas), 1)
end)

test("with the map open a refresh draws at once", function()
    eq(Draws(RefreshBoth), 2)
end)

test("the contest layer hears its own settings only", function()
    eq(Draws(function() ns.Fire("SETTINGS_CHANGED", "indicator") end), 0)
    for _, key in ipairs({ "contestHelper", "contestAreas", "contestAreasWhen" }) do
        eq(Draws(function() ns.Fire("SETTINGS_CHANGED", key) end), 1, key)
    end
    settings.contestAreas = false
    ns.Fire("SETTINGS_CHANGED", "contestAreas")
    eq(Shown(contest.areas), 0)
end)

test("a spot's icon is asked of the game until it gives one", function()
    local asked = 0
    local known
    with({ { C_Item, "GetItemIconByID", function()
        asked = asked + 1
        return known
    end } }, function()
        flat[4], flat[5], flat[6] = nil, nil, nil
        ns.Pools.private.Changed()
        eq(pool.icons[1].texture, ns.GameData.Icons.unknownItem)
        known = 777
        ns.PoolLayer.Refresh()
        eq(pool.icons[1].texture, 777)
        asked = 0
        ns.PoolLayer.Refresh()
        eq(asked, 0)
    end)
end)
