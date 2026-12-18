-- Catalog/BestPlaces.lua, UI/PlaceList.lua and UI/BestPlacesTab.lua (spec 040, research R21): a spot or subzone with
-- pool catches carries the pools tag (a fish icon) and the tooltip line "This spot / subzone has fishing pools."; a
-- zone with fishing pool spots or pool catches only the line "This zone has fishing pools." (the author's check of
-- 2026-12-18: nearly every fishing zone has spots, so a zone's tag told nothing); the others neither.

local FISH = 6291
local POOL_AREA, OPEN_AREA = 9001, 9002 -- in no town of TownFactions
item_prices[FISH] = 10
item_icons[6358] = 1001
area_names[POOL_AREA], area_names[OPEN_AREA] = "Pool Bay", "Open Shore"
map_names[3303], map_names[3304] = "Pool Zone", "Plain Zone"
waypoint_maps[3303], waypoint_maps[3304] = true, true
player_level, player_faction = 60, "Alliance"
local function cell(x, area, pool)
    return { c = 60, m = 0, t = 600, k = 1, px = x * 600, py = 300 * 60, a = { [area] = 60 },
        i = { [FISH] = { 60, 60 } }, p = pool and { c = 20, m = 0, i = { [FISH] = { 20, 20 } } } or nil }
end
load_addon(function()
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = {
        ["3303:0:11"] = cell(15, POOL_AREA, true),
        ["3303:0:12"] = cell(25, POOL_AREA, false), -- Pool Bay: a subzone of two spots, one with pool catches
        ["3303:0:21"] = cell(35, OPEN_AREA, false),
        ["3304:0:11"] = cell(15, OPEN_AREA, false),
    } }
end)

local L = ns.L

local function open()
    ns.StatsFrame.OpenBest()
    flush_timers()
    tick(_G.OneKeyFishingStatsFrame)
    return _G.OneKeyFishingStatsFrame.bestPage
end

local function row(tab, name)
    for _, each in ipairs(scroll_rows(tab.places.box)) do
        if each.name.text == name or (each.name.text or ""):find(name .. " (", 1, true) == 1 then
            return each
        end
    end
end

test("PoolPlaces: the cells with pool catches", function()
    same(ns.CatchDB.PoolPlaces(3303), { ["11"] = true })
    same(ns.CatchDB.PoolPlaces(3304), {})
end)

local function Tooltip(each)
    tooltip_lines = {}
    each.scripts.OnEnter(each)
    return table.concat(tooltip_lines, "\n")
end

local function Has(text, key)
    return text:find(L[key], 1, true) ~= nil
end

test("the zone with pool catches: no tag, the zone's line; the other zone neither", function()
    local tab = open()
    local pool = assert(row(tab, "Pool Zone"), "listed")
    local plain = assert(row(tab, "Plain Zone"), "listed")
    eq(pool.poolTag:IsShown(), false, "no tag on a zone")
    eq(plain.poolTag:IsShown(), false, "not tagged")
    eq(Has(Tooltip(pool), "This zone has fishing pools."), true, "the zone's line")
    eq(Has(Tooltip(plain), "This zone has fishing pools."), false, "no line")
end)

-- Opens a row ("+") unless it is open already: the list keeps what is open between the tests.
local function expand(tab, each)
    if each.toggle.text == "+" then
        each.scripts.OnClick(each, "LeftButton")
    end
    return tab
end

local function spotRow(tab, digits)
    for _, each in ipairs(scroll_rows(tab.places.box)) do
        if each.element and each.element.kind == "spot" and each.element.place.cell == digits then
            return each
        end
    end
end

test("inside the zone: the subzone and the spot with pool catches carry the tag and their line, the others none",
    function()
    local tab = open()
    expand(tab, assert(row(tab, "Pool Zone")))
    local group = assert(row(tab, "Pool Bay"), "the subzone")
    eq(group.element.kind, "group", "a subzone of two spots")
    eq(group.poolTag:IsShown(), true, "the subzone tagged")
    eq(group.poolTag.texture, 1001, "the fish icon")
    local text = Tooltip(group)
    eq(Has(text, "This subzone has fishing pools."), true, "the subzone's line")
    eq(Has(text, "This spot has fishing pools."), false, "not the spot's")
    expand(tab, group)
    local pool, plain = assert(spotRow(tab, "11"), "the pool spot"), assert(spotRow(tab, "12"), "the open spot")
    eq(pool.poolTag:IsShown(), true, "the spot tagged")
    eq(Has(Tooltip(pool), "This spot has fishing pools."), true, "the spot's line")
    eq(plain.poolTag:IsShown(), false, "not tagged")
    eq(Has(Tooltip(plain), "This spot has fishing pools."), false, "no line")
    local open_ = assert(row(tab, "Open Shore"), "the open subzone's spot")
    eq(open_.poolTag:IsShown(), false, "not tagged")
    eq(Has(Tooltip(open_), "This spot has fishing pools."), false, "no line")
end)

test("a zone with bundled spots but no pool catches has the zone's line, no tag", function()
    map_world_sizes[3304] = { 1000, 1000 }
    ns.GameData.PoolSpots[3304] = { 500, 500, 2 ^ 17 }
    ns.Pools.private.Changed()
    local tab = open()
    local plain = assert(row(tab, "Plain Zone"))
    eq(plain.poolTag:IsShown(), false, "no tag")
    eq(Has(Tooltip(plain), "This zone has fishing pools."), true, "the line")
end)

test("the open page redraws on POOLS_CHANGED, with no new catch (the scroll box keeps its rows until then)", function()
    local tab = open()
    eq(Has(Tooltip(assert(row(tab, "Plain Zone"))), "This zone has fishing pools."), true)
    ns.GameData.PoolSpots[3304] = nil
    local redraws = 0
    with({ { ns.BestPlacesTab, "Refresh", function() redraws = redraws + 1 end } }, function()
        ns.Pools.private.Changed()
        tick(_G.OneKeyFishingStatsFrame)
    end)
    eq(redraws, 1)
    ns.BestPlacesTab.Refresh(true)
    eq(Has(Tooltip(assert(row(tab, "Plain Zone"))), "This zone has fishing pools."), false, "no line any more")
end)

test("the tag hides before a game restart after the update (no pool data loaded)", function()
    local parent = CreateFrame("Frame")
    local tag, campTag = parent:CreateTexture(), parent:CreateTexture()
    with({ { ns.GameData, "Pools", nil } }, function()
        ns.ShowPoolTag(tag, campTag, parent:CreateFontString(), true)
    end)
    eq(tag:IsShown(), false)
end)
