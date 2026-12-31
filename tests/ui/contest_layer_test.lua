-- UI/ContestMapLayer.lua (spec 025, research R20 to R22): one data provider per map canvas, added at login, with one
-- pin acquired once; one texture per square, tinted by band, half the alpha when one player caught there, 1.6 squares
-- wide; only on map 1434 while Contest.AreasShown(); the minimap's areas around the player, within the view radius,
-- turned by the facing when the minimap rotates; contestAreasWhen "day" (Sunday 13:00 to the end) or "always".

fishing_rank = 150
player_map_id = 1434
player_map_position = { 0.3, 0.75 }
map_world_sizes[1434] = { 6380, 4250 }
set_realm_clock(realm_epoch(2026, 12, 13, 14, 30))
load_addon(function()
    ns.SeedData.contest = { map = 1434, grid = 50, squares = {
        [37 * 50 + 15] = { t = 80, p = 3 }, -- at the player: green
        [37 * 50 + 16] = { t = 30, p = 1 }, -- next to it: orange, pale
        [2] = { t = 50, p = 2 }, -- far away: yellow
    } }
end)
local settings = ns.db.settings
Minimap:SetSize(200, 200)

local function shownTextures(owner)
    local list = {}
    for _, texture in ipairs(owner.areas or {}) do
        if texture:IsShown() then
            table.insert(list, texture)
        end
    end
    return list
end

-- The contest layer's provider and pin: the first ones (UI/ContestMapLayer.lua loads before UI/PoolMapLayer.lua, whose
-- provider comes second, spec 040).
local provider = world_map_providers[1]
local pin = world_map_acquired[1]
local CONTEST_PIN = "OneKeyFishingContestPinTemplate"

local function contest_pins()
    local count = 0
    for _, acquired in ipairs(world_map_acquired) do
        count = count + (acquired.pinTemplate == CONTEST_PIN and 1 or 0)
    end
    return count
end

local function near_color(texture, r, g, b, a, what)
    local c = texture.vertexColor
    near(c[1], r, what .. " r")
    near(c[2], g, what .. " g")
    near(c[3], b, what .. " b")
    near(c[4], a, what .. " alpha")
end

local function byX(list)
    table.sort(list, function(a, b) return anchor(a, "CENTER")[4] < anchor(b, "CENTER")[4] end)
    return list
end

test("one provider at login, one pin, never acquired again", function()
    eq(pin.pinTemplate, CONTEST_PIN, "the contest's pin")
    eq(#world_map_providers, 2, "one provider per layer")
    eq(contest_pins(), 1, "one pin")
    provider:RefreshAllData()
    WorldMapFrame:ChangeMap(1434)
    WorldMapFrame:ResizeCanvas(1200, 800)
    eq(contest_pins(), 1, "still one")
    eq(pin.frameLevelType, "PIN_FRAME_LEVEL_FOG_OF_WAR", "the fog's level")
end)

test("one texture per square, tinted by band, pale for one player, 1.6 squares wide", function()
    ns.ContestLayer.Refresh()
    local list = byX(shownTextures(pin))
    eq(#list, 3, "three squares")
    eq(pin.width, 1200, "the pin covers the canvas")
    local far, here, next = list[1], list[2], list[3]
    near_color(here, 0.1, 0.85, 0.1, 0.7, "green")
    near_color(next, 1, 0.5, 0.05, 0.35, "orange, pale")
    near_color(far, 1, 0.85, 0.1, 0.7, "yellow")
    near(here.width, 1200 / 50 * 1.6, "1.6 squares")
    local point = anchor(here, "CENTER")
    near(point[4], 15.5 / 50 * 1200, "x")
    near(point[5], -37.5 / 50 * 800, "y")
end)

test("none on another map (the continent)", function()
    WorldMapFrame:ChangeMap(1415)
    eq(#shownTextures(pin), 0, "nothing")
    WorldMapFrame:ChangeMap(1434)
    eq(#shownTextures(pin), 3, "back")
end)

test("the minimap: the areas within the view, around the player", function()
    ns.ContestLayer.Refresh()
    local overlay -- the first masked child of Minimap: the pools layer's comes later (spec 040)
    for _, frame in ipairs(frames) do
        if frame.parent == Minimap and frame.mask then
            overlay = frame
            break
        end
    end
    assert(overlay, "the overlay")
    eq(overlay:IsShown(), true, "shown in Stranglethorn Vale")
    local list = byX(shownTextures(overlay))
    eq(#list, 2, "the far square is outside the view")
    local here, next = list[1], list[2]
    local point = anchor(here, "CENTER")
    local scale = 100 / 233
    near(point[4], 0.5 / 50 * 6380 * scale, "x from the player")
    near(point[5], 0, "the square's centre is level with the player")
    near(anchor(next, "CENTER")[4], 1.5 / 50 * 6380 * scale, "the next square")
    near(here.vertexColor[4], 0.35, "fainter on the minimap, over its own icons")
    -- Rotating: a quarter turn moves the next square from the east to the north or south.
    C_CVar.SetCVar("rotateMinimap", "1")
    fire("CVAR_UPDATE", "rotateMinimap", "1")
    player_facing = math.pi / 2
    ns.ContestLayer.Refresh()
    local turned = anchor(byX(shownTextures(overlay))[1], "CENTER")
    eq(math.abs(turned[4]) < math.abs(point[4]), true, "turned")
    C_CVar.SetCVar("rotateMinimap", "0")
    fire("CVAR_UPDATE", "rotateMinimap", "0")
    player_facing = nil
    player_map_id = 1429
    ns.ContestLayer.Refresh()
    eq(overlay:IsShown(), false, "elsewhere")
    player_map_id = 1434
    with({ { ns.Contest, "Squares", function() return {}, 0, 50 end } }, function()
        ns.ContestLayer.Refresh()
        eq(overlay:IsShown(), false, "no squares: hidden, nothing to place every frame")
    end)
    ns.ContestLayer.Refresh()
    eq(overlay:IsShown(), true, "back")
end)

test("the day's window, always, and the switches", function()
    set_realm_clock(realm_epoch(2026, 12, 16, 10, 0)) -- Wednesday
    ns.ContestLayer.Refresh()
    eq(#shownTextures(pin), 0, "not on Wednesday")
    settings.contestAreasWhen = "always"
    ns.ContestLayer.Refresh()
    eq(#shownTextures(pin), 3, "always")
    settings.contestAreas = false
    ns.ContestLayer.Refresh()
    eq(#shownTextures(pin), 0, "the row off")
    settings.contestAreas, settings.contestHelper = true, false
    ns.ContestLayer.Refresh()
    eq(#shownTextures(pin), 0, "the main switch off")
    settings.contestHelper, settings.contestAreasWhen = true, "day"
    set_realm_clock(realm_epoch(2026, 12, 20, 13, 0)) -- Sunday 13:00
    ns.ContestLayer.Refresh()
    eq(#shownTextures(pin), 3, "Sunday from 13:00")
end)

test("the zone map gets its own provider when it loads", function()
    make_battlefield_map()
    fire("ADDON_LOADED", "Blizzard_BattlefieldMap")
    eq(#world_map_providers, 4, "a second provider of each layer (the pools layer's, spec 040)")
    eq(world_map_providers[3]:GetMap(), BattlefieldMapFrame, "on the zone map")
end)

test("the minute's ticker starts with the first redraw that finds the clock (review 2026-12-11)", function()
    realm_clock = nil
    advance(61) -- the running ticker meets no clock and stops
    set_realm_clock(realm_epoch(2026, 12, 27, 12, 59) + 30) -- Sunday 12:59:30, the day's window not open yet
    fire("ZONE_CHANGED_NEW_AREA")
    eq(#shownTextures(pin), 0, "before 13:00")
    advance(61)
    eq(#shownTextures(pin), 3, "13:00 came with no event: the ticker drew it")
end)
