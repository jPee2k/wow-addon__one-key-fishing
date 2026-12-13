-- UI/StatsCompact.lua (spec 025, research R15): the Extravaganza's line under the numbers while the counter shows,
-- "Master Angler until <day, time>" while the title lasts (any day, anywhere: the main switch and contestCompact
-- only); the window grows by a line for each and the icon row moves down; back to the base height without them.

local TASTY = 19807
fishing_rank = 150
player_map_id = 1434
titles_known[37] = true -- Master Angler
set_realm_clock(realm_epoch(2026, 12, 13, 14, 48))
load_addon()
ns.db.settings.compactWithMode = false
local L, StatsCompact = ns.L, ns.StatsCompact

ns.StatsFrame.Toggle()
local window = _G.OneKeyFishingStatsFrame
local compact = window.compact
window.fold.scripts.OnClick(window.fold, "LeftButton")

local function texts()
    ns.StatsFrame.Tick()
    return compact.contest[1].text, compact.contest[2].text
end

test("the counter line during the contest; the window a line taller", function()
    bag_items[TASTY] = 2
    fire("BAG_UPDATE_DELAYED")
    local line1, line2 = texts()
    eq(line1, L["Tastyfish %d/%d"]:format(2, 40) .. " \194\183 " .. L["%s left"]:format("1:12"), "joined")
    eq(line2, "", "one line")
    eq(window:GetHeight(), StatsCompact.HEIGHT + 14, "a line taller")
end)

test("hidden with contestCompact off, elsewhere, after the contest; the base height", function()
    ns.db.settings.contestCompact = false
    eq(texts(), "", "row off")
    eq(window:GetHeight(), StatsCompact.HEIGHT, "base height")
    ns.db.settings.contestCompact = true
    player_map_id = 1429
    eq(texts(), "", "elsewhere")
    player_map_id = 1434
end)

test("Master Angler until <day, time>: any day, anywhere; it replaces the counter's title", function()
    ns.charDB.contest.won = true
    local titleUntil = realm_epoch(2026, 12, 20, 2, 48)
    local titleLine = L["Master Angler until %s"]:format(ns.Contest.DayText(titleUntil))
    ns.charDB.contest.titleUntil = titleUntil
    local line1, line2 = texts()
    eq(line1, titleLine, "the title's line")
    eq(line2, "", "no second Master Angler")
    player_map_id = 1429
    set_realm_clock(realm_epoch(2026, 12, 16, 10, 0))
    eq(texts(), titleLine, "Wednesday, elsewhere")
    ns.db.settings.contestHelper = false
    eq(texts(), "", "main switch off")
    ns.db.settings.contestHelper = true
    set_realm_clock(realm_epoch(2026, 12, 20, 3, 0))
    eq(texts(), "", "the title ended")
    eq(window:GetHeight(), StatsCompact.HEIGHT, "base height")
end)

test("a contest line coming on the tick near the screen's bottom keeps the window on it (review 2026-12-11)", function()
    set_realm_clock(realm_epoch(2026, 12, 27, 14, 48))
    player_map_id = 1434
    ns.db.settings.contestCompact = false
    texts()
    eq(window:GetHeight(), StatsCompact.HEIGHT, "base height")
    window:ClearAllPoints()
    window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 100, StatsCompact.HEIGHT) -- its bottom on the screen's edge
    ns.db.settings.contestCompact = true
    texts()
    eq(window:GetHeight(), StatsCompact.HEIGHT + 14, "a line taller")
    eq(window:GetTop(), StatsCompact.HEIGHT + 14, "moved up by the new line")
end)
