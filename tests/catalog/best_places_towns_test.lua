-- Catalog/BestPlaces.lua: Safe for me keeps the character out of the other faction's towns (specs/037-simple-batch
-- research R13, User Story 3 scenarios 1-6). A spot in such a town carries `town`, and so does its subzone's group;
-- with Safe for me on it is left out before grouping, and a zone left empty says why. The zones' numbers are the same
-- either way.

local FISH = 6291
item_prices[FISH] = 10
local TARREN_MILL, SOUTHSHORE, BOOTY_BAY = 272, 271, 35 -- Horde town, Alliance town, a neutral town (not listed)
local function cell(c, x, y, area)
    return { c = c, m = 0, t = c * 10, k = 1, px = x * c * 10, py = y * c * 10, a = area and { [area] = c } or nil,
        i = { [FISH] = { c, c } } }
end
area_names[TARREN_MILL], area_names[SOUTHSHORE], area_names[BOOTY_BAY] = "Tarren Mill", "Southshore", "Booty Bay"
waypoint_maps[3300], waypoint_maps[3301], waypoint_maps[3302] = true, true, true
player_level = 30
load_addon(function()
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = {
        -- A contested zone with towns of both sides, a neutral town and a spot without a subzone
        ["3300:0:11"] = cell(90, 15, 15, TARREN_MILL),
        ["3300:0:12"] = cell(80, 15, 25, TARREN_MILL),
        ["3300:0:21"] = cell(70, 25, 15, SOUTHSHORE),
        ["3300:0:22"] = cell(60, 25, 25, SOUTHSHORE),
        ["3300:0:31"] = cell(50, 35, 15, BOOTY_BAY),
        ["3300:0:41"] = cell(40, 45, 15, nil),
        -- A zone whose every spot is in Tarren Mill
        ["3301:0:11"] = cell(90, 15, 15, TARREN_MILL),
        ["3301:0:12"] = cell(80, 15, 25, TARREN_MILL),
        -- Areas the client cannot name share "No subzone": a town of the other side beside a plain spot
        ["3302:0:11"] = cell(90, 15, 15, 2103), -- Menethil Keep (Alliance)
        ["3302:0:12"] = cell(80, 15, 25, 9999),
        ["3302:0:13"] = cell(70, 15, 35, 9998),
        ["3302:0:21"] = cell(60, 25, 15, BOOTY_BAY), -- a named subzone: two groups, so No subzone is one
    } }
end)

local BestPlaces = ns.BestPlaces
local FILTER = { range = "all", source = "all", water = "all", bonus = "all" }

-- The elements by area: a group by its key (false: "No subzone"), a lone spot by its area ("none" without one).
local function byArea(list)
    local out = {}
    for _, element in ipairs(list) do
        out[element.area == nil and "none" or element.area] = element
    end
    return out
end

local function spots(mapID, faction, safe)
    player_faction = faction
    BestPlaces.SetSafe(safe)
    return BestPlaces.Spots(mapID, FILTER)
end

test("an Alliance character with Safe for me on: no spot of Tarren Mill, the rest shown, no note (2.1)", function()
    local list, note = spots(3300, "Alliance", true)
    local areas = byArea(list)
    eq(areas[TARREN_MILL], nil, "Tarren Mill left out")
    assert(areas[SOUTHSHORE] and #areas[SOUTHSHORE].spots == 2, "Southshore's group")
    assert(areas[BOOTY_BAY], "Booty Bay")
    assert(areas.none, "the spot without a subzone")
    eq(note, nil, "no note")
    for _, element in ipairs(list) do
        eq(element.town, nil, "nothing marked")
    end
end)

test("Safe for me off: Tarren Mill's group and spots carry the Horde, nothing else is marked (2.2)", function()
    local list = spots(3300, "Alliance", false)
    local areas = byArea(list)
    local tarren = assert(areas[TARREN_MILL], "Tarren Mill shown")
    eq(tarren.town, "Horde", "the group")
    for _, spot in ipairs(tarren.spots) do
        eq(spot.town, "Horde", "spot " .. spot.cell)
    end
    for area, element in pairs(areas) do
        if area ~= TARREN_MILL then
            eq(element.town, nil, "area " .. tostring(area))
        end
    end
end)

test("a Horde character: Southshore the other way round (2.3)", function()
    local areas = byArea(spots(3300, "Horde", true))
    eq(areas[SOUTHSHORE], nil, "Southshore left out")
    assert(areas[TARREN_MILL], "Tarren Mill shown")
    eq(areas[TARREN_MILL].town, nil, "a Horde town is no hostile town")
    areas = byArea(spots(3300, "Horde", false))
    eq(areas[SOUTHSHORE].town, "Alliance", "marked with Safe for me off")
end)

test("a zone of hostile town spots only: an empty list and the note (2.4)", function()
    local list, note = spots(3301, "Alliance", true)
    eq(#list, 0, "nothing shown")
    eq(note, "hostileTowns", "the note")
    list, note = spots(3301, "Alliance", false)
    eq(#list, 2, "both spots with Safe for me off")
    eq(note, nil, "no note")
end)

test("a character of no known faction: nothing hidden, nothing marked (2.6, FR-026)", function()
    local list, note = spots(3300, nil, true)
    local areas = byArea(list)
    assert(areas[TARREN_MILL] and areas[SOUTHSHORE], "both towns shown")
    eq(note, nil, "no note")
    for _, element in ipairs(list) do
        eq(element.town, nil, "nothing marked")
    end
end)

test("the zones' numbers are the same with Safe for me on and off (FR-025)", function()
    player_faction = "Alliance"
    local function zone(safe)
        BestPlaces.SetSafe(safe)
        BestPlaces.Zones(FILTER)
        flush_timers()
        for _, entry in ipairs(BestPlaces.Zones(FILTER)) do
            if entry.mapID == 3301 then
                return entry
            end
        end
    end
    local on, off = zone(true), zone(false)
    assert(on and off, "the town-only zone is listed both ways")
    eq(on.goldPerHour, off.goldPerHour, "gold per hour")
    eq(on.catches, off.catches, "catches")
end)

test("a group's numbers and pin come from its shown spots (2.5)", function()
    local southshore = byArea(spots(3300, "Alliance", true))[SOUTHSHORE]
    eq(southshore.catches, 130, "70 + 60")
    eq(southshore.pin, southshore.spots[1].pin, "its best spot's pin")
end)

test("No subzone mixing a hostile town and other spots is not marked; its town spot is", function()
    local group = assert(byArea(spots(3302, "Horde", false))[false], "the No subzone group")
    eq(#group.spots, 3, "its three spots")
    eq(group.town, nil, "the group is not a town")
    local marked = 0
    for _, spot in ipairs(group.spots) do
        marked = marked + (spot.town == "Alliance" and 1 or 0)
    end
    eq(marked, 1, "Menethil Keep's spot")
end)
