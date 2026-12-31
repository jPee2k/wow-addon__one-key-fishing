-- "What can be caught here" on a fresh install with a bundled seed: numbers from the first login.

player_map_id = 1415
player_map_position = { 0.43, 0.78 }
fishing_rank = 230
load_addon(function()
    ns.SeedData = {
        epoch = 1, built = "2026-12-01", build = "1.60.1", absorbed = {}, resets = {},
        cells = { ["1415:3:47"] = { c = 120, m = 8, t = 1300, i = { [6291] = { 90, 95 }, [6303] = { 30, 30 } } } },
    }
end)

local L = ns.L
ns.StatsFrame.Toggle()
local window = _G.OneKeyFishingStatsFrame
local here = stats_page("herePage")
click(L["What can be caught here"], window)

test("a character with no catches sees the bundled numbers", function()
    eq(here.counts.text:sub(1, #"120 catches"), (L["%d catches"]):format(120), "catches")
    eq(list_rows(here.list)[1].header.text, L["Fish"], "both are fish: one kind header first (spec 014)")
    eq(list_rows(here.list)[2].itemID, 6291, "most caught first")
    eq(list_rows(here.list)[2].chance.text, "75%", "90 of 120")
    eq(list_rows(here.list)[3].chance.text, "25%", "30 of 120")
    eq(here.hint.text, L["Click an item to see where else it is caught."], "no note: the seed is there")
end)

test("Only mine shows that nothing of their own was caught here", function()
    ns.CatchHere.SetSource("mine")
    eq(here.message.text, L["Nothing has been caught here yet."], "empty text")
    ns.CatchHere.SetSource("all")
end)
