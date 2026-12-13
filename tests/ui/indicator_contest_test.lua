-- UI/Indicator.lua (spec 025, research R15): the Extravaganza's two lines under the session time, in its place with the
-- timer off; green at 40, the forecast red when late, "Master Angler" after the win; hidden outside the contest,
-- outside Stranglethorn Vale and with contestIndicator off.

local TASTY = 19807
fishing_rank = 150
player_map_id = 1434
set_realm_clock(realm_epoch(2026, 12, 13, 14, 48))
load_addon()
local L = ns.L
local frame = OneKeyFishingIndicator
local GREEN, RED, WHITE = "0.1 1 0.1", "1 0.27 0.27", "1 1 1"

ns.db.settings.indicator = true
enter_fishing_mode()

local function color(text)
    local c = text.textColor
    return c[1] .. " " .. c[2] .. " " .. c[3]
end

local function lines()
    tick(frame, 1)
    return frame.contest1.text, frame.contest2.text
end

local function bags(count)
    bag_items[TASTY] = count
    fire("BAG_UPDATE_DELAYED")
end

test("the two lines under the session time", function()
    ns.db.settings.sessionTimer = true
    bags(2)
    local line1, line2 = lines()
    eq(line1, L["Tastyfish %d/%d"]:format(2, 40), "line 1")
    eq(line2, L["%s left"]:format("1:12"), "line 2")
    eq(color(frame.contest1), WHITE, "white")
    eq(anchor(frame.contest1, "TOP")[2], frame.timer, "under the timer")
end)

test("in the timer's place with the timer off", function()
    ns.db.settings.sessionTimer = false
    lines()
    local point = anchor(frame.contest1, "TOP")
    eq(point[2], frame.label, "under the label")
    eq(point[5], -14, "the timer's place")
    ns.db.settings.sessionTimer = true
end)

test("green at 40, the forecast red when late", function()
    bags(40)
    local _, line2 = lines()
    eq(line2, L["Bring them to Riggle"], "bring them")
    eq(color(frame.contest1), GREEN, "count green")
    eq(color(frame.contest2), GREEN, "line 2 green")
    advance(400) -- 400 s fished in fishing mode
    bags(3)
    lines()
    eq(color(frame.contest2), RED, "late")
end)

test("Master Angler after the win", function()
    ns.charDB.contest.won = true
    local line1, line2 = lines()
    eq(line1, L["Master Angler"], "the title")
    eq(line2, "", "one line")
    ns.charDB.contest.won = nil
end)

test("hidden with contestIndicator off, outside Stranglethorn Vale, outside the contest", function()
    ns.db.settings.contestIndicator = false
    eq(lines(), "", "row off")
    ns.db.settings.contestIndicator = true
    player_map_id = 1429
    eq(lines(), "", "elsewhere")
    player_map_id = 1434
    set_realm_clock(realm_epoch(2026, 12, 13, 16, 10))
    eq(lines(), "", "the turn-in hour")
end)
