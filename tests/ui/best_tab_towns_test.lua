-- UI/BestPlacesTab.lua and UI/PlaceList.lua (specs/037-simple-batch research R14, FR-023, FR-024): a town of the other
-- faction is red with its tooltip line when Safe for me is off; a zone of such towns only shows one note line when it
-- is on. The tests share one login and run in order.

local FISH, CHEST = 6291, 6355
local TARREN_MILL, SOUTHSHORE = 272, 271 -- a Horde town, an Alliance town
item_prices[FISH], item_prices[CHEST] = 10, 100
area_names[TARREN_MILL], area_names[SOUTHSHORE] = "Tarren Mill", "Southshore"
map_names[3303], map_names[3304] = "Hillsbrad Foothills", "Alterac Mountains"
waypoint_maps[3303], waypoint_maps[3304] = true, true
player_level, player_faction = 33, "Alliance"
local function cell(x, area)
    return { c = 60, m = 0, t = 600, k = 1, px = x * 600, py = 300 * 60, a = { [area] = 60 },
        i = { [FISH] = { 30, 30 }, [CHEST] = { 30, 30 } } }
end
load_addon(function()
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = {
        ["3303:0:11"] = cell(15, TARREN_MILL),
        ["3303:0:12"] = cell(25, TARREN_MILL),
        ["3303:0:21"] = cell(35, SOUTHSHORE),
        ["3304:0:11"] = cell(15, TARREN_MILL),
        ["3304:0:12"] = cell(25, TARREN_MILL),
    } }
end)

local L = ns.L

local function open()
    ns.StatsFrame.OpenBest()
    flush_timers()
    tick(_G.OneKeyFishingStatsFrame)
    return _G.OneKeyFishingStatsFrame.bestPage
end

-- The row whose name is `name`, or starts with it (a lone spot: "Southshore (35, 30)").
local function row(tab, name)
    for _, each in ipairs(scroll_rows(tab.places.box)) do
        if each.name.text == name or (each.name.text or ""):find(name .. " (", 1, true) == 1 then
            return each
        end
    end
end

test("Safe for me off: the other side's town is red and its tooltip names the side", function()
    ns.BestPlaces.SetSafe(false)
    local tab = open()
    local hillsbrad = assert(row(tab, "Hillsbrad Foothills"), "the zone is listed")
    hillsbrad.scripts.OnClick(hillsbrad, "LeftButton")
    local tarren = assert(row(tab, "Tarren Mill"), "Tarren Mill's group")
    eq(tarren.name.textColor[2], 0.3, "its name in red")
    eq(assert(row(tab, "Southshore"), "Southshore's spot").name.textColor[2], 1, "the own side's town is not red")
    eq(row(tab, "Hillsbrad Foothills").name.textColor[2], 1, "the zone is not red")
    tooltip_lines = {}
    tarren.scripts.OnEnter(tarren)
    eq(tooltip_lines[2], L["A town of the Horde"], "the tooltip names the side")
    hillsbrad.scripts.OnClick(hillsbrad, "LeftButton") -- folded again
end)

test("Safe for me on: a zone of hostile towns only shows the note, without a pin, numbers or tooltip", function()
    ns.BestPlaces.SetSafe(true)
    local tab = open()
    local alterac = assert(row(tab, "Alterac Mountains"), "the zone is still listed")
    alterac.scripts.OnClick(alterac, "LeftButton")
    local note = assert(row(tab, L["Every spot here is in a town of the other faction."]), "the note line")
    assert(not note.pinButton:IsShown(), "no pin")
    eq(note.toggle.text, "", "no toggle")
    eq(note.gold.text, "", "no numbers")
    tooltip_lines = {}
    note.scripts.OnEnter(note)
    eq(#tooltip_lines, 0, "no tooltip")
    note.scripts.OnClick(note, "LeftButton") -- nothing to open
    eq(row(tab, "Tarren Mill"), nil, "Hillsbrad's Tarren Mill stays hidden")
end)
