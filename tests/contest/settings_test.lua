-- The Extravaganza's switches (spec 025, data-model "Settings", FR-024, FR-025): the defaults; each row off stops only
-- its part, at once (SETTINGS_CHANGED); the main switch off stops every notice, toast, counter, pin, area and the
-- tooltip line, but not the window.

local TASTY = 19807
fishing_rank = 150
player_map_id = 1434
waypoint_maps[1434] = true
set_realm_clock(realm_epoch(2026, 12, 11, 10, 0)) -- Friday: no threshold due
local notices = {}
load_addon(function()
    ns.On("CONTEST_NOTICE", function(text) table.insert(notices, text) end)
end)
local L, Contest, settings = ns.L, ns.Contest, ns.db.settings
ns.db.settings.indicator = true
enter_fishing_mode()

local function at(day, hour, minute)
    notices = {}
    set_realm_clock(realm_epoch(2026, 12, day, hour, minute))
    Contest.Check()
end

local function switch(key, value)
    settings[key] = value
    ns.Fire("SETTINGS_CHANGED", key)
end

test("the defaults", function()
    for _, key in ipairs({ "contestHelper", "contestBefore", "contestDuring", "contestIndicator", "contestCompact",
        "contestPin", "contestAreas" }) do
        eq(settings[key], true, key)
    end
    eq(settings.contestAreasWhen, "day", "areas on contest day")
end)

test("contestBefore off: no threshold; on again, it comes", function()
    switch("contestBefore", false)
    at(13, 13, 56)
    eq(#notices, 0, "no threshold")
    switch("contestBefore", true)
    at(13, 13, 57)
    eq(#notices, 1, "the nearest threshold")
end)

test("contestDuring off: no start, the counter still shows", function()
    switch("contestDuring", false)
    at(13, 14, 1)
    eq(#notices, 0, "no start notice")
    eq(Contest.ShowsCounter("indicator"), true, "the counter is another row")
    switch("contestDuring", true)
end)

test("contestIndicator off: the indicator's lines go at once, the compact view's stay", function()
    tick(OneKeyFishingIndicator, 1)
    assert(OneKeyFishingIndicator.contest1.text ~= "", "the counter under the indicator")
    switch("contestIndicator", false)
    eq(OneKeyFishingIndicator.contest1.text, "", "gone at once")
    eq(Contest.ShowsCounter("compact"), true, "the compact view's counter stays")
    switch("contestIndicator", true)
    eq(OneKeyFishingIndicator.contest1.text ~= "", true, "back at once")
    switch("contestCompact", false)
    eq(Contest.ShowsCounter("compact"), false, "compact off")
    eq(Contest.ShowsCounter("indicator"), true, "the indicator's stays")
    switch("contestCompact", true)
end)

test("contestPin off: the 40 toast without the pin", function()
    switch("contestPin", false)
    waypoint_sets = {}
    bag_items[TASTY] = 39
    fire("BAG_UPDATE_DELAYED")
    notices = {}
    bag_items[TASTY] = 40
    fire("BAG_UPDATE_DELAYED")
    eq(notices[1], L["40 Speckled Tastyfish: bring them to Riggle Bassbait"], "the toast")
    eq(#waypoint_sets, 0, "no pin")
    switch("contestPin", true)
end)

test("contestAreas off: no areas; always shows them outside the contest day", function()
    eq(Contest.AreasShown(), true, "on contest day")
    switch("contestAreas", false)
    eq(Contest.AreasShown(), false, "off")
    switch("contestAreas", true)
    at(16, 10, 0)
    eq(Contest.AreasShown(), false, "Wednesday: not with day")
    switch("contestAreasWhen", "always")
    eq(Contest.AreasShown(), true, "always")
    switch("contestAreasWhen", "day")
end)

test("the main switch off: no notice, toast, counter, area or tooltip line", function()
    at(20, 13, 30) -- the next contest: thresholds due
    notices = {}
    switch("contestHelper", false)
    at(20, 13, 56)
    eq(#notices, 0, "no notice")
    eq(Contest.TooltipLine(), nil, "no tooltip line")
    at(20, 14, 30)
    eq(#notices, 0, "no start")
    eq(Contest.ShowsCounter("indicator"), false, "no counter")
    eq(OneKeyFishingIndicator.contest1.text, "", "the indicator's lines gone")
    eq(Contest.AreasShown(), false, "no areas")
    bag_items[TASTY] = 0
    fire("BAG_UPDATE_DELAYED")
    bag_items[TASTY] = 40
    fire("BAG_UPDATE_DELAYED")
    eq(#notices, 0, "no 40 toast")
    ns.Fire("FISH_CAUGHT", { { link = "[Fish]", itemID = 19805, quantity = 1, quality = 2 } }, 1)
    eq(#notices, 0, "no rare fish toast")
    switch("contestHelper", true)
end)
